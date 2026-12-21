#!/usr/bin/env python3
"""Judges a Bash command by what it runs, for git-guards.py and plugins/git-guards.js.

Reads the command on stdin and prints one JSON object:
  push_main      a `git push <remote> main|master` runs, unless --force or --delete
  push_unsure    a push that may reach main, as with --all, a glob or a variable refspec
  rebase         a `git rebase` runs, other than --abort or --quit
  branch_names   the names of the branches a git command creates
  branch_creations  one {name, start, worktree, moves_head} per branch a git command creates, start being its start point or null
  head_moves     the branch each `git checkout` or `git switch` of an existing branch moves HEAD to
  tip_changes    how many git commands in the run write to the current branch (commit, merge, cherry-pick, reset, pull and the like)
  push_refspecs  the refspec words after the remote of each `git push`, leaving out refspecs that delete
  block          the reason a gh or git commit rule denies, or null
  delete         {"decision": "none" | "allow" | "ask" | "deny", "reason": text}

The parsing is runner-pipe-guard.py's scanner, loaded from its file so every guard splits a command line the same way.
Only real command words and arguments count, after the scanner removes quotes, so `'rm' foo`, `\\rm foo` and `r''m foo` are rm.
A commit message, a grep pattern, echo text, a comment, a heredoc body fed to cat and a redirection such as >/dev/null are data.
A `-c` string, a find -exec command and text piped into a shell are read too, but a command word the guard cannot resolve is let through.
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
# Inline code that starts a program is read for a deleter named in it: os.system("rm x"), execSync("rm x").
INLINE_SHELL_OUT = re.compile(
    r"(^|[^\w])(os\.(system|popen|exec\w*|spawn\w*)|subprocess\.\w+|execSync|execFileSync|execFile|exec"
    r"|spawnSync|spawn|system|popen|Open3\.\w+)\s*\("
)
DELETER_WORD = re.compile(r"(^|[^\w])(rm|rmdir|unlink|shred)([^\w]|$)")
PERL_UNLINK = re.compile(r"(^|[^\w])unlink\b")
RSYNC_DELETE = re.compile(r"--(del|delete[a-z-]*|remove-(source|sent)-files)(=.*)?")
# An attached -c<key>=<value> or -C<dir> is one option, as is any flag.
GIT_OPTION = re.compile(r"--?[A-Za-z][A-Za-z-]*(=\S+)?|-[cC]\S+")
INTERPRETER = re.compile(r"(python[0-9.]*|node(js)?|deno|bun|ruby|perl)")
SAFE_WORD = re.compile(r"[A-Za-z0-9_./*?~=+,@:%-]*")
GIT_VALUE_OPTIONS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}
LAUNCHER_NAMES = {"xargs", "uv", "uvx", "npx", "pipx", "poetry"}
XARGS_VALUE_LETTERS = set("nLPdsEaIJ")
XARGS_LONG_VALUE_OPTIONS = {
    "--max-args",
    "--max-lines",
    "--max-procs",
    "--max-chars",
    "--delimiter",
    "--arg-file",
    "--process-slot-var",
}
ENV_VALUE_FLAGS = {"-u", "-C", "-S", "--chdir", "--unset"}
SHELL_LONG_VALUE_OPTIONS = {"--rcfile", "--init-file"}
POSITIONAL = r"\$(?:\d|\{\d+\}|[@*]|\{[@*]\})"
POSITIONAL_REFERENCE = re.compile(rf'"({POSITIONAL})"|(?<!\\)({POSITIONAL})')
POSITIONAL_SAFE_TEXT = re.compile(r"[A-Za-z0-9_./*?~=+,@:%{}\s-]*")
# Wrappers beyond the scanner's: each runs the command that follows its own flags.
EXTRA_WRAPPER_VALUE_FLAGS = {
    "setsid": set(),
    "ionice": {"-c", "-n", "-p", "-P", "-u"},
    "busybox": set(),
    "watch": {"-n", "--interval", "-d"},
    "time": {"-f", "-o", "--format", "--output"},
}
FLOCK_VALUE_FLAGS = {"-w", "--timeout", "-E", "--conflict-exit-code"}
DELETER_NAMES = {"rmdir", "unlink", "shred"}
DELETER_COMMANDS = DELETER_NAMES | {"rm"}
PUSH_REMOTE_MAIN = {"main", "master"}
PUSH_VALUE_OPTIONS = {"-o", "--push-option", "--receive-pack", "--exec", "--repo"}
PUSH_UNSURE_LONG_OPTIONS = {"--all", "--branches", "--mirror"}
GIT_PUSH_LONG_OPTIONS = {
    "--verbose",
    "--quiet",
    "--repo",
    "--all",
    "--branches",
    "--mirror",
    "--delete",
    "--tags",
    "--dry-run",
    "--porcelain",
    "--force",
    "--force-with-lease",
    "--force-if-includes",
    "--recurse-submodules",
    "--thin",
    "--receive-pack",
    "--exec",
    "--set-upstream",
    "--progress",
    "--prune",
    "--verify",
    "--follow-tags",
    "--signed",
    "--atomic",
    "--push-option",
    "--ipv4",
    "--ipv6",
}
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
    "other_deleter": "git clean, rsync that removes files, a move into /dev/null, inline code that deletes, or text piped into a shell that runs it: confirm what it runs.",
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
    reads_commands_from_input: bool = False


@dataclass
class ShellCall:
    """What the arguments of a shell command ask it to run."""

    string: str = None
    operands: list = field(default_factory=list)
    has_string_option: bool = False
    reads_standard_input: bool = False


def load_scanner():
    spec = importlib.util.spec_from_file_location("runner_pipe_guard", SCANNER_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


# The scanner is loaded once, so the helpers shared with the other guards read as plain names here.
SCANNER = load_scanner()
# Shells the scanner does not list are read the same way, so a string given to one is still judged.
SHELLS = SCANNER.SHELLS | {"ksh", "mksh", "ash", "fish", "csh", "tcsh", "rbash"}
name_of = SCANNER.name_of
is_command_query = SCANNER.is_command_query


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


def flock_command(words):
    """The command flock runs: after its flags and the lock file, or the string given to -c."""

    if "-c" in words[1:-1]:
        return ["sh", "-c", words[words.index("-c") + 1]]

    return SCANNER.strip_flags(words[1:], FLOCK_VALUE_FLAGS)[1:]


def split_xargs(words):
    """The command line xargs launches, after its options and their values."""
    index = 1

    while index < len(words) and words[index].startswith("-"):
        option = words[index]
        index += 1

        if option == "--":
            break

        if option.startswith("--"):
            index += option in XARGS_LONG_VALUE_OPTIONS

            continue

        for offset, letter in enumerate(option[1:], start=2):
            if letter in XARGS_VALUE_LETTERS:
                index += not option[offset:]

                break

            if letter in "ile":
                break

    return words[index:]


def head_words(scanner, words):
    """The words from the real command on: assignments, reserved words, wrappers and launchers dropped."""

    return strip_wrappers(scanner, words)[0]


def strip_wrappers(scanner, words):
    """The real command's words, and whether an xargs was dropped on the way, since it takes the pipe."""
    via_xargs = False

    while words:
        head = words[0]
        name = name_of(words)

        if name in EXTRA_WRAPPER_VALUE_FLAGS:
            words = scanner.strip_flags(words[1:], EXTRA_WRAPPER_VALUE_FLAGS[name])
        elif name == "flock":
            words = flock_command(words)
        elif scanner.ASSIGNMENT.match(head) or head in scanner.RESERVED_WORDS:
            words = words[1:]
        elif is_command_query(words):
            return [], via_xargs
        elif name == "env":
            words = scanner.strip_flags(words[1:], ENV_VALUE_FLAGS)
        elif name in scanner.WRAPPERS:
            words = scanner.strip_flags(words[1:], scanner.WRAPPERS[name])
        elif name == "timeout":
            words = scanner.strip_flags(words[1:], {"-s", "-k"})[1:]
        elif name in LAUNCHER_NAMES:
            via_xargs = via_xargs or name == "xargs"
            rest = split_xargs(words) if name == "xargs" else words[1:]
            words = [word for word in rest if word not in ("run", "exec")]
        else:
            break

    return words, via_xargs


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


def runs_of(scanner, text):
    """Every command that runs, in order, through substitutions, `bash -c` strings and find -exec, and whether a quote is open."""
    commands, unclosed = parse(scanner, text)
    runs = []
    previous = None

    for command in commands:
        piped_in = previous is not None and (
            previous.operator in scanner.PIPES or previous.group_piped
        )
        previous = command
        made, made_unclosed = make_runs(
            scanner,
            command.words,
            bodies=getattr(command, "heredoc_bodies", []),
            piped_in=piped_in,
            fed_here=getattr(command, "fed_here", False),
        )
        runs.extend(made)
        unclosed = unclosed or made_unclosed

    return runs, unclosed


def shell_call(words):
    """How the shell at the head of `words` is called, or None when the command is not a shell."""

    if name_of(words) not in SHELLS:
        return None

    call = ShellCall()
    arguments = words[1:]
    index = 0

    while index < len(arguments) and arguments[index][:1] in ("-", "+"):
        option = arguments[index]
        index += 1

        if option in ("--", "-"):
            break

        index += read_shell_option(call, option)

    rest = arguments[index:]

    if call.has_string_option:
        call.string = rest[0] if rest else None
        call.operands = rest[1:]
    else:
        call.reads_standard_input = call.reads_standard_input or not rest

    return call


def read_shell_option(call, option):
    """Records what a shell option asks for and returns how many words after it are its values."""

    if option.startswith("--"):
        return int(option in SHELL_LONG_VALUE_OPTIONS)

    values = 0

    for letter in option[1:]:
        if option[0] == "+":
            values += letter in "oO"
        elif letter == "c":
            call.has_string_option = True
        elif letter == "s":
            call.reads_standard_input = True
        elif letter in "oO":
            values += 1

    return values


def fill_positionals(script, call, shell_name):
    """The script with each positional parameter replaced by the plain operand it names."""
    positionals = call.operands or [shell_name]

    def operand_text(match):
        name = (match.group(1) or match.group(2)).strip("${}")
        values = positionals[1:] if name in ("@", "*") else positionals[int(name) :][:1]
        text = " ".join(values)

        return text if POSITIONAL_SAFE_TEXT.fullmatch(text) else match.group(0)

    return POSITIONAL_REFERENCE.sub(operand_text, script)


def make_runs(scanner, raw, bodies=(), piped_in=False, fed_here=False):
    """The run of one command, then each run inside it, a -c script or a find -exec command."""
    words, via_xargs = strip_wrappers(scanner, raw)
    call = shell_call(words)
    script = None

    if call is not None and call.string is not None:
        script = fill_positionals(call.string, call, name_of(words))
    elif name_of(words) == "eval":
        script = " ".join(words[1:])

    runs = [
        Run(
            raw=raw,
            words=words,
            bodies=list(bodies),
            piped_in=piped_in and not via_xargs,
            fed_here=fed_here,
            reads_commands_from_input=call is not None
            and call.reads_standard_input
            and not call.has_string_option,
        )
    ]
    unclosed = False

    if script is not None:
        inner, unclosed = runs_of(scanner, script)
        runs.extend(inner)

    for sub in find_exec_commands(words) if name_of(words) == "find" else []:
        inner, inner_unclosed = make_runs(scanner, sub)
        runs.extend(inner)
        unclosed = unclosed or inner_unclosed

    return runs, unclosed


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
        return run.reads_commands_from_input and (run.piped_in or run.fed_here)

    if INTERPRETER.fullmatch(name):
        return inline_deletes(name, "\n".join(words[1:] + run.bodies))

    return False


def inline_deletes(interpreter, code):
    """Inline code that calls a delete function, or starts a program that names a deleter, or is perl's unlink."""

    if INLINE_DELETE.search(code):
        return True

    if INLINE_SHELL_OUT.search(code) and DELETER_WORD.search(code):
        return True

    return interpreter == "perl" and PERL_UNLINK.search(code) is not None


def delete_verdict(runs, top_commands):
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

    if any(is_other_deleter(run) for run in runs):
        return "ask", MESSAGES["other_deleter"]

    return "none", ""


def runs_git(run, subcommand):
    return name_of(run.words) == "git" and git_args(run.words[1:])[:1] == [subcommand]


def pushes_to_main(runs):
    """Returns "main" when a push sends a ref to main or master, "unsure" when it may, else ""."""
    found = ""

    for run in runs:
        raw_names = [SCANNER.base_name(word) for word in run.raw]

        if "xargs" in raw_names:
            after = run.raw[raw_names.index("xargs") + 1 :]

            if "git" in after and "push" in after:
                return "main"

        if runs_git(run, "push"):
            verdict = push_verdict(git_args(run.words[1:])[1:])

            if verdict == "main":
                return "main"

            found = found or verdict

    return found


def push_refspecs(runs):
    """The refspec words after the remote of each git push, leaving out the refspecs and pushes that delete."""
    pushes = []

    for run in runs:
        if not runs_git(run, "push"):
            continue
        args = git_args(run.words[1:])[1:]
        positional = positional_words(args, PUSH_VALUE_OPTIONS)[1:]
        kept = [refspec for refspec in positional if not refspec.startswith(":")]

        if "--delete" in args or "-d" in args or (positional and not kept):
            continue
        pushes.append(kept)

    return pushes


def push_destination(refspec):
    """The branch a push refspec writes, taking the right of a colon and one heads prefix."""
    destination = refspec.lstrip("+").rsplit(":", 1)[-1]

    if destination.startswith("refs/heads/"):
        destination = destination.removeprefix("refs/heads/")
    elif destination.startswith("heads/"):
        destination = destination.removeprefix("heads/")

    return destination


def push_flag_is_unsure(word):
    """Whether a long option pushes whole refs or is an unambiguous prefix of one that does."""

    if not word.startswith("--") or word.startswith("--no-"):
        return False

    matches = [option for option in GIT_PUSH_LONG_OPTIONS if option.startswith(word)]

    return len(matches) == 1 and matches[0] in PUSH_UNSURE_LONG_OPTIONS


def push_verdict(args):
    """Returns "main" when a push names main or master, "unsure" when it may, else ""."""
    positional = []
    unsure = False
    skip = False

    for word in args:
        if skip:
            skip = False
        elif word in PUSH_VALUE_OPTIONS:
            skip = True
        elif word == "--delete" or word.startswith("--force"):
            return ""
        elif push_flag_is_unsure(word):
            unsure = True
        elif not word.startswith("-"):
            positional.append(word)

    for refspec in positional[1:]:
        if push_destination(refspec) in PUSH_REMOTE_MAIN:
            return "main"

        unsure = unsure or any(mark in refspec for mark in "*$`{}[]?()")

    return "unsure" if unsure else ""


def rebases(runs):
    for run in runs:
        if runs_git(run, "rebase"):
            rest = git_args(run.words[1:])[1:]

            if "--abort" not in rest and "--quit" not in rest:
                return True

    return False


# Any option outside these makes `git branch` list, delete or rename rather than create.
BRANCH_CREATE_OPTIONS = frozenset(
    "-f --force -t --track --no-track -q --quiet --create-reflog --no-create-reflog -c -C --copy".split()
)
BRANCH_COPY_OPTIONS = frozenset({"-c", "-C", "--copy"})
CHECKOUT_CREATE_FLAGS = ("-b", "-B")
SWITCH_CREATE_FLAGS = ("-c", "-C", "--create", "--force-create")
WORKTREE_CREATE_FLAGS = ("-b", "-B")
# Worktree options that take a value, so the value is not mistaken for the path or start point.
WORKTREE_VALUE_OPTIONS = frozenset({"--reason"})


def take_option(words, flags):
    """The value of the first of flags in words, spaced or attached as in -bname, and the words left without them."""

    for index, word in enumerate(words):
        if word in flags and index + 1 < len(words):
            return words[index + 1], words[:index] + words[index + 2 :]

        attached = any(len(flag) == 2 and word.startswith(flag) and len(word) > 2 for flag in flags)

        if attached and not word.startswith("--"):
            return word[2:], words[:index] + words[index + 1 :]

    return None, words


def positional_words(words, value_flags=()):
    """The words that are neither an option nor the value of one of value_flags."""
    kept = []
    skip = False

    for word in words:
        if skip:
            skip = False
        elif word in value_flags:
            skip = True
        elif not word.startswith("-"):
            kept.append(word)

    return kept


def creation(name, start, worktree=False, moves_head=False):
    return {"name": name, "start": start, "worktree": worktree, "moves_head": moves_head}


def branch_command_creation(args):
    """The branch `git branch <args>` creates or copies to, or None for a list, delete or rename."""

    if any(word.startswith("-") and word.split("=")[0] not in BRANCH_CREATE_OPTIONS for word in args):
        return None
    words = positional_words(args)

    if not words:
        return None

    if BRANCH_COPY_OPTIONS.intersection(args):
        return creation(words[-1], words[0] if len(words) > 1 else None)

    return creation(words[0], words[1] if len(words) > 1 else None)


def branch_creation(sub, args):
    """The branch a checkout, switch, branch or worktree add creates, or None."""

    if sub in ("checkout", "switch"):
        flags = CHECKOUT_CREATE_FLAGS if sub == "checkout" else SWITCH_CREATE_FLAGS
        name, rest = take_option(args, flags)
        words = positional_words(rest)

        return creation(name, words[0] if words else None, moves_head=True) if name else None

    if sub == "branch":
        return branch_command_creation(args)

    if sub == "worktree" and args[:1] == ["add"]:
        name, rest = take_option(args[1:], WORKTREE_CREATE_FLAGS)
        words = positional_words(rest, WORKTREE_VALUE_OPTIONS)

        return creation(name, words[1] if len(words) > 1 else None, worktree=True) if name else None

    return None


def head_move(sub, args):
    """The existing branch a checkout or switch moves HEAD to, or None for a creation, a pathspec or no single branch."""

    if sub not in ("checkout", "switch") or "--" in args or branch_creation(sub, args):
        return None
    words = [word for word in args if word == "-" or not word.startswith("-")]

    return words[0] if len(words) == 1 else None


def git_subcommands(runs):
    """Each git run's subcommand and the arguments after it."""

    for run in runs:
        if name_of(run.words) == "git":
            rest = git_args(run.words[1:])

            yield (rest[0] if rest else ""), rest[1:]


TIP_WRITING_SUBCOMMANDS = frozenset(
    "commit merge cherry-pick reset pull revert am rebase".split()
)


def tip_changes(runs):
    return sum(1 for sub, _ in git_subcommands(runs) if sub in TIP_WRITING_SUBCOMMANDS)


def branch_creations(runs):
    found = (branch_creation(sub, args) for sub, args in git_subcommands(runs))

    return [one for one in found if one]


def head_moves(runs):
    found = (head_move(sub, args) for sub, args in git_subcommands(runs))

    return [one for one in found if one]


def branch_names(runs):
    return [one["name"] for one in branch_creations(runs)]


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
    scanner = SCANNER
    runs, unclosed = runs_of(scanner, text)
    top_commands, _ = parse(scanner, text)

    if unclosed:
        loose, _ = parse(scanner, text.replace("'", " ").replace('"', " "))
        runs += [
            Run(raw=command.words, words=head_words(scanner, command.words))
            for command in loose
        ]

    decision, reason = delete_verdict(runs, top_commands)
    push = pushes_to_main(runs)

    return {
        "push_main": push == "main",
        "push_unsure": push == "unsure",
        "rebase": rebases(runs),
        "branch_names": branch_names(runs),
        "branch_creations": branch_creations(runs),
        "head_moves": head_moves(runs),
        "tip_changes": tip_changes(runs),
        "push_refspecs": push_refspecs(runs),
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
