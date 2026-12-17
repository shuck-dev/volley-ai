#!/usr/bin/env python3
"""Judges a Bash command by what it runs, for git-guards.sh and plugins/git-guards.js.

Reads the command on stdin and prints one JSON object:
  push_main      a `git push <remote> main|master` runs (the caller then decides by directory), unless --force or --delete
  rebase         a `git rebase` runs, other than --abort or --quit
  branch_names   the names of the branches a git command creates
  block          the reason a gh or git commit rule denies, or null
  delete         {"decision": "none" | "allow" | "ask" | "deny", "reason": text}

The parsing is runner-pipe-guard.py's scanner, loaded from its file so every guard splits a command line the same way.
Only real command words and arguments count, after the scanner removes quotes, so `'rm' foo`, `\\rm foo` and `r''m foo` are rm.
A commit message, a grep pattern, echo text, a comment, a heredoc body fed to cat and a redirection such as >/dev/null are data.
A command word that cannot be known before it runs (`$RM foo`, `eval`) or a command that does not parse asks.
An input the script cannot handle prints nothing and exits 1, so the caller fails open.
"""

import importlib.util
import json
import os
import re
import sys
from dataclasses import dataclass, field

SCANNER_PATH = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "runner-pipe-guard.py"
)

INLINE_DELETE = re.compile(
    r"(^|[^\w])(os\.(remove|unlink|rmdir|removedirs)|shutil\.rmtree)([^\w]|$)"
    r"|\.(rm|rmdir|unlink)(Sync)?\s*\("
    r"|(^|[^\w.])(rm|rmdir|unlink)Sync\s*\("
)
RSYNC_DELETE = re.compile(r"--(del|delete[a-z-]*|remove-(source|sent)-files)(=.*)?")
GIT_OPTION = re.compile(r"--?[A-Za-z][A-Za-z-]*(=\S+)?")
INTERPRETER = re.compile(r"(python[0-9.]*|node(js)?|deno|bun|ruby|perl)")
SAFE_WORD = re.compile(r"[A-Za-z0-9_./*?~=+,@:%-]*")
GIT_VALUE_OPTIONS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}
LAUNCHER_VALUE_FLAGS = {
    "xargs": {"-n", "-I", "-L", "-P", "-d", "-s", "-E", "-a", "-i"},
    "uv": set(),
    "uvx": set(),
    "npx": set(),
    "pipx": set(),
    "poetry": set(),
}
ENV_VALUE_FLAGS = {"-u", "-C", "-S", "--chdir", "--unset"}
DELETER_NAMES = {"rmdir", "unlink", "shred"}
SHELLS = {"bash", "sh", "zsh", "dash"}
PUSH_REMOTE_MAIN = {"main", "master"}
GH_VALUE_OPTIONS = {"-R", "--repo"}
API_WRITE_FLAGS = {"-f", "-F", "--field", "--raw-field", "--method"}
COMMENT_ENDPOINT = re.compile(r"/(comments|reviews|replies)([/?]|$)")

MESSAGES = {
    "pr_close": "gh pr close is blocked. Josh closes and merges challenges. If a PR should be superseded, tell Josh and let him close it.",
    "no_verify": "git commit --no-verify is blocked. Pre-commit hooks (gdlint, gdformat, gut) must run. Fix the failures instead of bypassing them.",
    "comment": "Posting PR/issue comments is blocked. Comments and reviews are for humans; report findings to Josh in chat instead.",
    "api_comment": "Posting to a comments/reviews/replies endpoint via gh api is blocked. Comments and reviews are for humans; report findings to Josh in chat instead.",
    "zz_mixed": "rm of zz-named scratch files shares the line with another command: confirm the whole line.",
    "chained": "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step.",
    "recursive_force": "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh.",
    "deleter": "A deleting command (rm, rmdir, unlink, shred, find -delete) that is not a plain zz-named scratch rm: confirm what it deletes.",
    "other_deleter": "git clean, rsync that removes files, a move into /dev/null, inline code that deletes, or a shell run from a string: confirm what it deletes.",
    "dynamic": "A command word is a variable, an expansion or eval, or the command does not parse, so what it runs is not known before it runs: confirm what it deletes.",
    "zz_only": "rm of zz-named scratch files only (no recursion): allowed without a prompt.",
}


@dataclass
class Run:
    """One command that runs: its words as written, its words after wrappers, and what feeds it."""

    raw: list
    words: list
    bodies: list = field(default_factory=list)
    piped_in: bool = False
    fed_here: bool = False
    shell_script: bool = False


def load_scanner():
    spec = importlib.util.spec_from_file_location("runner_pipe_guard", SCANNER_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


def make_reader(scanner):
    """A scanner that also keeps heredoc bodies, here-strings, redirections and unclosed quotes."""

    class Reader(scanner.Scanner):
        def __init__(self, source):
            super().__init__(source)
            self.line_start = 0
            self.fed_here = False
            self.redirected = False
            self.unclosed = False

        def scan_double_quoted(self):
            start = self.position
            text = super().scan_double_quoted()

            if self.position <= start or self.text[self.position - 1] != '"':
                self.unclosed = True

            return text

        def scan_redirect(self, builder):
            self.redirected = True
            self.fed_here = self.fed_here or self.text.startswith("<<", self.position)
            super().scan_redirect(builder)

        def finish(self, builder, operator):
            before = len(self.commands)
            stdout_redirected = builder.stdout_redirected
            super().finish(builder, operator)

            if len(self.commands) > before:
                self.commands[-1].fed_here = self.fed_here
                self.commands[-1].redirected = self.redirected or stdout_redirected
                self.fed_here = False
                self.redirected = False

        def skip_heredoc_bodies(self):
            first, self.line_start = self.line_start, len(self.commands)
            bodies = []

            for delimiter in self.heredoc_delimiters:
                body = []

                while self.position < len(self.text):
                    end = self.text.find("\n", self.position)
                    end = len(self.text) if end < 0 else end
                    line = self.text[self.position : end]
                    self.position = min(end + 1, len(self.text))

                    if line.lstrip("\t") == delimiter:
                        break

                    body.append(line)

                bodies.append("\n".join(body))

            self.heredoc_delimiters.clear()

            for command in self.commands[first : self.line_start]:
                command.heredoc_bodies = bodies

    return Reader


def parse(scanner, text):
    """The simple commands of `text` and whether a quote was left open."""
    reader = make_reader(scanner)(text)
    reader.scan()
    unclosed = reader.unclosed or (
        reader.position > len(text) and not text.endswith("\\")
    )

    return reader.commands, unclosed


def name_of(words):
    return words[0].rsplit("/", 1)[-1] if words else ""


def is_command_query(words):
    """`command -v x` looks a command up and runs nothing."""
    flags = [word for word in words[1:] if word.startswith("-")]

    return name_of(words) == "command" and any("v" in flag.lower() for flag in flags)


def head_words(scanner, words):
    """The words from the real command on: assignments, reserved words, wrappers and launchers dropped."""

    while words:
        head = words[0]
        name = name_of(words)

        if scanner.ASSIGNMENT.match(head) or head in scanner.RESERVED_WORDS:
            words = words[1:]
        elif is_command_query(words):
            return []
        elif name == "env":
            words = scanner.strip_flags(words[1:], ENV_VALUE_FLAGS)
        elif name in scanner.WRAPPERS:
            words = scanner.strip_flags(words[1:], scanner.WRAPPERS[name])
        elif name == "timeout":
            words = scanner.strip_flags(words[1:], {"-s", "-k"})[1:]
        elif name in LAUNCHER_VALUE_FLAGS:
            rest = scanner.strip_flags(words[1:], LAUNCHER_VALUE_FLAGS[name])
            words = [word for word in rest if word not in ("run", "exec")]
        else:
            break

    return words


def shell_script_of(words):
    """The `-c` string of a shell command, else None. A shell given a script file runs no string."""

    if name_of(words) not in SHELLS:
        return None

    for index, word in enumerate(words[1:], start=1):
        if not word.startswith("-"):
            return None

        if "c" in word[1:] and not word.startswith("--"):
            return words[index + 1] if index + 1 < len(words) else ""

    return None


def find_exec_commands(words):
    """The command lines after find's -exec, -execdir, -ok and -okdir, each ended by `;` or `+`."""
    commands = []
    current = None

    for word in words[1:]:
        if current is not None and word in (";", "+"):
            commands.append(current)
            current = None
        elif current is not None:
            current.append(word)
        elif word in ("-exec", "-execdir", "-ok", "-okdir"):
            current = []

    return commands + ([current] if current else [])


def runs_of(scanner, text, top_level=True):
    """Every command that runs, in order, through substitutions, `bash -c` strings and find -exec."""
    commands, unclosed = parse(scanner, text)
    runs = []
    previous = None

    for command in commands:
        words = head_words(scanner, command.words)
        piped_in = previous is not None and (
            previous.operator in scanner.PIPES or previous.group_piped
        )
        previous = command
        script = shell_script_of(words)
        run = Run(
            raw=command.words,
            words=words,
            bodies=getattr(command, "heredoc_bodies", []),
            piped_in=piped_in,
            fed_here=getattr(command, "fed_here", False),
            shell_script=script is not None,
        )
        runs.append(run)

        if script is not None:
            inner, inner_unclosed = runs_of(scanner, script, top_level=False)
            runs.extend(inner)
            unclosed = unclosed or inner_unclosed

        for sub in find_exec_commands(words) if name_of(words) == "find" else []:
            runs.append(Run(raw=sub, words=head_words(scanner, sub)))

    return (runs, unclosed) if not top_level else (runs, unclosed, commands)


def git_args(words):
    """What follows `git` once only git's own options (-C dir, -c key=value, --flag) are skipped."""
    index = 0

    while index < len(words):
        if words[index] in GIT_VALUE_OPTIONS:
            index += 2
        elif GIT_OPTION.fullmatch(words[index]):
            index += 1
        else:
            break

    return words[index:]


def gh_args(words):
    index = 0

    while index < len(words):
        if words[index] in GH_VALUE_OPTIONS:
            index += 2
        elif words[index].startswith("-"):
            index += 1
        else:
            break

    return words[index:]


def has_dry_run(args):
    """A dry-run flag in git clean's arguments. The word after -e or --exclude is a pattern, not a flag."""
    skip = False

    for word in args:
        if skip:
            skip = False
        elif word == "--dry-run":
            return True
        elif word == "--exclude":
            skip = True
        elif word.startswith("-") and not word.startswith("--"):
            for index, letter in enumerate(word[1:], start=1):
                if letter == "n":
                    return True

                if letter == "e":
                    skip = index + 1 == len(word)

                    break

    return False


def is_zz_rm(command):
    """A plain rm of zz-named files: no recursion, no redirection, every target's basename holds zz."""
    words = command.words

    if words[:1] != ["rm"] or getattr(command, "redirected", False):
        return False

    if not all(SAFE_WORD.fullmatch(word) for word in words):
        return False
    past_options = False
    targets = 0

    for word in words[1:]:
        if not past_options:
            if word == "--":
                past_options = True

                continue

            if word in ("--force", "--verbose"):
                continue

            if word.startswith("-"):
                if not re.fullmatch(r"-[fviI]+", word):
                    return False

                continue

        if "zz" not in word.rsplit("/", 1)[-1]:
            return False

        targets += 1

    return targets > 0


def rm_flags(words):
    """Whether an rm's arguments hold a recursive flag and a force flag, in any spelling."""
    recursive = False
    force = False

    for word in words[1:]:
        if word == "--":
            break

        if word == "--recursive":
            recursive = True
        elif word == "--force":
            force = True
        elif word.startswith("-") and not word.startswith("--"):
            recursive = recursive or any(letter in "rR" for letter in word[1:])
            force = force or "f" in word[1:]

    return recursive, force


def is_deleter(run):
    name = name_of(run.words)

    return (
        name == "rm"
        or name in DELETER_NAMES
        or (name == "find" and "-delete" in run.words)
    )


def is_other_deleter(run):
    words = run.words
    name = name_of(words)

    if name == "git":
        rest = git_args(words[1:])

        return rest[:1] == ["clean"] and not has_dry_run(rest[1:])

    if name == "rsync":
        return any(RSYNC_DELETE.fullmatch(word) for word in words[1:])

    if name == "mv":
        return "/dev/null" in words[1:]

    if name in SHELLS:
        return run.shell_script or run.piped_in or run.fed_here

    if INTERPRETER.fullmatch(name):
        return INLINE_DELETE.search("\n".join(words[1:] + run.bodies)) is not None

    return False


def is_unknowable(run):
    """A command word that is an expansion, or eval, runs something this guard cannot read."""
    head = run.words[0] if run.words else ""

    return "$" in head or "`" in head or name_of(run.words) == "eval"


def delete_verdict(runs, top_commands, unclosed):
    rm_runs = [run for run in runs if name_of(run.words) == "rm"]
    zz_commands = [command for command in top_commands if is_zz_rm(command)]

    if rm_runs and len(zz_commands) == len(rm_runs):
        if len(zz_commands) == len(top_commands):
            return "allow", MESSAGES["zz_only"]

        return "ask", MESSAGES["zz_mixed"]

    if rm_runs and len(top_commands) > 1:
        return "deny", MESSAGES["chained"]

    for run in rm_runs:
        recursive, force = rm_flags(run.words)

        if recursive and force:
            return "deny", MESSAGES["recursive_force"]

    if any(is_deleter(run) for run in runs):
        return "ask", MESSAGES["deleter"]

    if unclosed or any(is_unknowable(run) for run in runs):
        return "ask", MESSAGES["dynamic"]

    if any(is_other_deleter(run) for run in runs):
        return "ask", MESSAGES["other_deleter"]

    return "none", ""


def runs_git(run, subcommand):
    return name_of(run.words) == "git" and git_args(run.words[1:])[:1] == [subcommand]


def pushes_to_main(runs):
    for run in runs:
        raw_names = [word.rsplit("/", 1)[-1] for word in run.raw]

        if "xargs" in raw_names:
            after = run.raw[raw_names.index("xargs") + 1 :]

            if "git" in after and "push" in after:
                return True

        if not runs_git(run, "push"):
            continue

        rest = git_args(run.words[1:])[1:]
        forced = any(word == "--delete" or word.startswith("--force") for word in rest)
        rest = rest[1:] if rest[:1] == ["-u"] else rest

        if not forced and len(rest) >= 2 and rest[1] in PUSH_REMOTE_MAIN:
            return True

    return False


def rebases(runs):
    for run in runs:
        if runs_git(run, "rebase"):
            rest = git_args(run.words[1:])[1:]

            if "--abort" not in rest and "--quit" not in rest:
                return True

    return False


def first_option_value(words, flag):
    return words[words.index(flag) + 1] if flag in words[:-1] else None


def branch_names(runs):
    names = []

    for run in runs:
        if name_of(run.words) != "git":
            continue
        rest = git_args(run.words[1:])
        sub, args = rest[:1], rest[1:]
        created = None

        if sub == ["checkout"]:
            created = first_option_value(args, "-b")
        elif sub == ["switch"]:
            created = first_option_value(args, "-c")
        elif sub == ["branch"]:
            created = next((word for word in args if not word.startswith("-")), None)
        elif sub == ["worktree"] and args[:1] == ["add"]:
            created = first_option_value(args, "-b")

        if created:
            names.append(created)

    return names


def commit_skips_hooks(rest):
    """`git commit --no-verify` or -n, read past the values of -m and -F so a message is not a flag."""
    skip = False

    for word in rest:
        if skip:
            skip = False
        elif word == "--no-verify":
            return True
        elif word in ("--message", "--file"):
            skip = True
        elif word.startswith("-") and not word.startswith("--"):
            for index, letter in enumerate(word[1:], start=1):
                if letter == "n":
                    return True

                if letter in "mFCcu":
                    skip = index + 1 == len(word)

                    break

    return False


def api_posts_comment(args):
    method_write = any(
        arg in ("POST", "PATCH") and args[index - 1] == "-X"
        for index, arg in enumerate(args)
        if index > 0
    ) or any(arg.startswith(("-XPOST", "-XPATCH")) for arg in args)
    field_write = any(
        arg in API_WRITE_FLAGS
        or arg.startswith(("--field=", "--raw-field=", "--method="))
        for arg in args
    )
    endpoint = any(COMMENT_ENDPOINT.search(arg) for arg in args)

    return (method_write or field_write) and endpoint


def block_reason(runs):
    for run in runs:
        name = name_of(run.words)

        if runs_git(run, "commit") and commit_skips_hooks(git_args(run.words[1:])[1:]):
            return MESSAGES["no_verify"]

        if name != "gh":
            continue
        rest = gh_args(run.words[1:])

        if rest[:2] == ["pr", "close"]:
            return MESSAGES["pr_close"]

        if rest[:2] in (["pr", "comment"], ["issue", "comment"], ["pr", "review"]):
            return MESSAGES["comment"]

        if rest[:1] == ["api"] and api_posts_comment(rest[1:]):
            return MESSAGES["api_comment"]

    return None


def judge(text):
    scanner = load_scanner()
    runs, unclosed, top_commands = runs_of(scanner, text)

    if unclosed:
        loose, _ = parse(scanner, text.replace("'", " ").replace('"', " "))
        runs += [
            Run(raw=command.words, words=head_words(scanner, command.words))
            for command in loose
        ]

    decision, reason = delete_verdict(runs, top_commands, unclosed)

    return {
        "push_main": pushes_to_main(runs),
        "rebase": rebases(runs),
        "branch_names": branch_names(runs),
        "block": block_reason(runs),
        "delete": {"decision": decision, "reason": reason},
    }


def main():
    try:
        print(json.dumps(judge(sys.stdin.read())))
    # Fails open so a parser bug never blocks a command.
    except Exception:  # noqa: BLE001
        sys.exit(1)


if __name__ == "__main__":
    main()
