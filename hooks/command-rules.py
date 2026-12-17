#!/usr/bin/env python3
"""Judges a Bash command by what it runs, for git-guards.sh and plugins/git-guards.js.

Reads the command on stdin and prints one JSON object:
  push_main      a `git push <remote> main|master` runs (the caller then decides by directory), unless --force or --delete
  push_unsure    a push that may reach main, as with --all, a glob or a variable refspec
  rebase         a `git rebase` runs, other than --abort or --quit
  branch_names   the names of the branches a git command creates
  block          the reason a gh or git commit rule denies, or null
  delete         {"decision": "none" | "allow" | "ask" | "deny", "reason": text}

The parsing is runner-pipe-guard.py's scanner, loaded from its file so every guard splits a command line the same way.
Only real command words and arguments count, after the scanner removes quotes, so `'rm' foo`, `\\rm foo` and `r''m foo` are rm.
A commit message, a grep pattern, echo text, a comment, a heredoc body fed to cat and a redirection such as >/dev/null are data.
A command word that cannot be known before it runs (`$RM foo`, `eval`), a command that does not parse and a shell `-c` string that cannot be read in full ask.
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
GIT_OPTION = re.compile(r"--?[A-Za-z][A-Za-z-]*(=\S+)?")
INTERPRETER = re.compile(r"(python[0-9.]*|node(js)?|deno|bun|ruby|perl)")
SAFE_WORD = re.compile(r"[A-Za-z0-9_./*?~=+,@:%-]*")
GIT_VALUE_OPTIONS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}
LAUNCHER_VALUE_FLAGS = {
    "xargs": set(),
    "uv": set(),
    "uvx": set(),
    "npx": set(),
    "pipx": set(),
    "poetry": set(),
}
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
SHELL_FLAG_OPTIONS = {
    "--norc",
    "--noprofile",
    "--posix",
    "--login",
    "--noediting",
    "--restricted",
    "--verbose",
    "--debugger",
}
UNQUOTED_EXPANSION_CHARACTERS = {"$", "*", "?", "[", "{", "~"}
EXPANSION_IN_DOUBLE_QUOTES = re.compile(r"\\.|(\$[A-Za-z0-9_{(@*#?!$-]|`)", re.DOTALL)
SCRIPT_TOKEN = re.compile(r"""\\.|'[^']*'|"(?:\\.|[^"\\])*"|[^\\'"]+""", re.DOTALL)
POSITIONAL = r"\$(?:\d|\{\d+\}|[@*]|\{[@*]\})"
POSITIONAL_REFERENCE = re.compile(rf'"({POSITIONAL})"|(?<!\\)({POSITIONAL})')
POSITIONAL_SAFE_WORD = re.compile(r"[A-Za-z0-9_./*?~=+,@:%{}-]*")
UNKNOWN_VALUE = "$unknown"
POSITIONAL_MENTION = re.compile(r"\$\{?[0-9@*#]")
FUNCTION_DEFINITION = re.compile(r"(^|[\s;&|(){}])(function\s|[A-Za-z_][\w.:-]*\s*\(\s*\))")
STANDARD_INPUT_PATH = re.compile(r"/dev/stdin|/dev/fd/0+|/proc/(self|thread-self|\d+)/fd/0+|-")
SOURCE_COMMANDS = {".", "source"}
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
# A command word that is not modelled above and not one of these may run its arguments, so a later rm word asks.
DATA_COMMAND_NAMES = """
man ls echo printf grep egrep fgrep rg ag ack ugrep zgrep cat which type whereis file stat less more
head tail wc diff cmp sort uniq tr tee test [ true false cd pushd popd mkdir touch cp ln chmod
chown apropos info help read set export unset alias source . basename dirname realpath readlink du df
ps kill jq yq tree find xxd hexdump sha256sum md5sum shasum date sleep wait exit return codespell
ruff shellcheck lefthook gh git rsync mv curl wget
"""
SHELL_KEYWORD_NAMES = "eval flock env timeout for while until select case function coproc do done fi esac in"
DATA_COMMANDS = set(DATA_COMMAND_NAMES.split())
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
    "hidden_deleter": "A command this guard does not recognise is given rm, rmdir, unlink or shred as an argument, so it may run it: confirm what it deletes.",
    "other_deleter": "git clean, rsync that removes files, a move into /dev/null, inline code that deletes, or a shell whose script is not known before it runs: confirm what it deletes.",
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
    shell_unreadable: bool = False


@dataclass
class ShellCall:
    """What the arguments of a shell command ask it to run."""

    string: str = None
    operands: list = field(default_factory=list)
    has_string_option: bool = False
    reads_standard_input: bool = False
    unsure: bool = False


class ExpandedWord(str):
    """A word the outer shell expands or globs before the command starts, so its text is not what runs."""


def load_scanner():
    spec = importlib.util.spec_from_file_location("runner_pipe_guard", SCANNER_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)

    return module


# The scanner is loaded once, so the helpers shared with the other guards read as plain names here.
SCANNER = load_scanner()
# Shells the scanner does not list are read the same way, so a string given to one is still judged.
SHELLS = SCANNER.SHELLS | {"ksh", "mksh", "ash", "fish", "csh", "tcsh", "rbash"}
KNOWN_COMMANDS = (
    DATA_COMMANDS
    | DELETER_COMMANDS
    | SHELLS
    | set(LAUNCHER_VALUE_FLAGS)
    | set(EXTRA_WRAPPER_VALUE_FLAGS)
    | set(SCANNER.WRAPPERS)
    | set(SHELL_KEYWORD_NAMES.split())
)
name_of = SCANNER.name_of
is_command_query = SCANNER.is_command_query


def make_reader(scanner):
    """A scanner that also keeps heredoc bodies, here-strings, redirections and unclosed quotes."""

    @dataclass
    class ExpandingBuilder(scanner.Builder):
        expanded: bool = False

        def add_text(self, text):
            if isinstance(text, ExpandedWord) or text in UNQUOTED_EXPANSION_CHARACTERS:
                self.expanded = True

            super().add_text(str(text))

        def end_word(self):
            expanded, self.expanded = self.expanded and self.has_word, False
            before = len(self.words)
            super().end_word()

            if expanded and len(self.words) > before:
                self.words[-1] = ExpandedWord(self.words[-1])

    class Reader(scanner.Scanner):
        builder_class = ExpandingBuilder

        def __init__(self, source):
            super().__init__(source)
            self.line_start = 0
            self.fed_here = False
            self.input_redirected = False
            self.redirected = False
            self.unclosed = False

        def scan_double_quoted(self):
            start = self.position
            text = super().scan_double_quoted()

            if self.position <= start or self.text[self.position - 1] != '"':
                self.unclosed = True

            if expands_in_double_quotes(self.text[start : self.position]):
                return ExpandedWord(text)

            return text

        def scan_substitution(self):
            return ExpandedWord(super().scan_substitution())

        def skip_braces(self):
            return ExpandedWord(super().skip_braces())

        def scan_backticks(self):
            return ExpandedWord(super().scan_backticks())

        def scan_extglob(self):
            return ExpandedWord(super().scan_extglob())

        def scan_redirect(self, builder):
            self.redirected = True
            self.fed_here = self.fed_here or self.text.startswith("<<", self.position)
            self.input_redirected = self.input_redirected or (
                self.text.startswith("<", self.position)
                and not self.text.startswith("<<", self.position)
            )
            super().scan_redirect(builder)

        def finish(self, builder, operator):
            before = len(self.commands)
            stdout_redirected = builder.stdout_redirected
            super().finish(builder, operator)

            if len(self.commands) > before:
                self.commands[-1].fed_here = self.fed_here
                self.commands[-1].input_redirected = self.input_redirected
                self.commands[-1].redirected = self.redirected or stdout_redirected
                self.fed_here = False
                self.input_redirected = False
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


def expands_in_double_quotes(source):
    """Whether the source of a double-quoted string holds an unescaped expansion."""

    return any(match.group(1) for match in EXPANSION_IN_DOUBLE_QUOTES.finditer(source))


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
    """The replacement string xargs substitutes, or None, and the command line it launches."""
    replacement = None
    index = 1

    while index < len(words) and words[index].startswith("-"):
        option = words[index]
        index += 1

        if option == "--":
            break

        if option.startswith("--"):
            index += option in XARGS_LONG_VALUE_OPTIONS

            if option == "--replace" or option.startswith("--replace="):
                replacement = option.partition("=")[2] or "{}"

            continue

        for offset, letter in enumerate(option[1:], start=2):
            attached = option[offset:]

            if letter in "IJ":
                replacement = attached or (words[index] if index < len(words) else None)
                index += not attached

                break

            if letter == "i":
                replacement = attached or "{}"

                break

            if letter in XARGS_VALUE_LETTERS:
                index += not attached

                break

            if letter in "el":
                break

    return replacement, words[index:]


def head_words(scanner, words):
    """The words from the real command on: assignments, reserved words, wrappers and launchers dropped."""

    return strip_wrappers(scanner, words)[0]


def strip_wrappers(scanner, words):
    """The real command's words, and the replacement string of each xargs dropped on the way, keyed by xargs."""
    launched = {}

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
            return []
        elif name == "env":
            words = scanner.strip_flags(words[1:], ENV_VALUE_FLAGS)
        elif name in scanner.WRAPPERS:
            words = scanner.strip_flags(words[1:], scanner.WRAPPERS[name])
        elif name == "timeout":
            words = scanner.strip_flags(words[1:], {"-s", "-k"})[1:]
        elif name in LAUNCHER_VALUE_FLAGS:
            if name == "xargs":
                launched["xargs"], rest = split_xargs(words)
            else:
                rest = scanner.strip_flags(words[1:], LAUNCHER_VALUE_FLAGS[name])

            words = [word for word in rest if word not in ("run", "exec")]
        else:
            break

    return words, launched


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


def runs_of(scanner, text, piped_in=False, fed_here=False, redirected_in=False):
    """Every command that runs, in order, through substitutions, `bash -c` strings and find -exec, and whether a quote is open."""
    commands, unclosed = parse(scanner, text)
    runs = []
    previous = None

    for command in commands:
        piped = piped_in or (
            previous is not None
            and (previous.operator in scanner.PIPES or previous.group_piped)
        )
        previous = command
        made, made_unclosed = make_runs(
            scanner,
            command.words,
            bodies=getattr(command, "heredoc_bodies", []),
            piped_in=piped,
            fed_here=fed_here or getattr(command, "fed_here", False),
            redirected_in=redirected_in or getattr(command, "input_redirected", False),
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
            call.unsure = option == "-"

            break

        index += read_shell_option(call, option)

    rest = arguments[index:]

    if call.has_string_option:
        call.string = rest[0] if rest else None
        call.operands = rest[1:]
    else:
        call.operands = rest
        call.reads_standard_input = call.reads_standard_input or not rest

    return call


def read_shell_option(call, option):
    """Records what a shell option asks for and returns how many words after it are its values."""

    if option.startswith("--"):
        call.unsure = call.unsure or not (
            option in SHELL_LONG_VALUE_OPTIONS or option in SHELL_FLAG_OPTIONS
        )

        return int(option in SHELL_LONG_VALUE_OPTIONS)

    values = 0

    for letter in option[1:]:
        if not letter.isalpha():
            call.unsure = True
        elif option[0] == "+":
            values += letter in "oO"
        elif letter == "c":
            call.has_string_option = True
        elif letter in "st":
            call.reads_standard_input = True
        elif letter in "oO":
            values += 1

    return values


def sets_positionals(scanner, script):
    """Whether a script shifts or sets its positional parameters, or defines a function that has its own."""

    if FUNCTION_DEFINITION.search(script):
        return True

    for command in parse(scanner, script)[0]:
        words = head_words(scanner, command.words)

        while name_of(words) == "builtin":
            words = head_words(scanner, words[1:])

        if name_of(words) == "shift" or (
            name_of(words) == "set" and has_set_operands(words[1:])
        ):
            return True

    return False


def has_set_operands(arguments):
    """Whether the arguments of `set` hold more than options, so they replace the positional parameters."""
    skip = False

    for argument in arguments:
        if skip:
            skip = False
        elif argument == "--" or argument[:1] not in ("-", "+"):
            return True
        elif not argument.startswith("--") and argument.endswith("o"):
            skip = True

    return False


def readable_script(scanner, call, shell_name, placeholders, appended):
    """The script a -c string runs, or None when it is not known before the command runs, `appended` when xargs adds items."""
    script = call.string
    unknown = (
        call.unsure
        or call.reads_standard_input
        or script is None
        or isinstance(script, ExpandedWord)
        or any(placeholder in script for placeholder in placeholders)
    )

    if unknown or (POSITIONAL_MENTION.search(script) and sets_positionals(scanner, script)):
        return None

    operands = list(call.operands)
    expanded = [isinstance(operand, ExpandedWord) for operand in operands]

    if any(expanded):
        first = expanded.index(True)
        operands[first:] = [UNKNOWN_VALUE] * len(operands[first:])
        appended = True

    positionals = operands or ([] if appended else [shell_name])

    return fill_positionals(script, positionals, placeholders, appended)


def fill_positionals(script, positionals, placeholders, appended):
    """The script with each positional parameter outside single quotes replaced by its value, or None when the quotes do not close."""

    if not POSITIONAL_REFERENCE.search(script):
        return script

    pieces = SCRIPT_TOKEN.findall(script)

    if "".join(pieces) != script:
        return None

    def operand_text(match):
        name = (match.group(1) or match.group(2)).strip("${}")

        if name in ("@", "*"):
            values = positionals[1:] + [UNKNOWN_VALUE] * appended
        else:
            values = positionals[int(name) :][:1] or [UNKNOWN_VALUE] * appended

        return " ".join(known_text(value, placeholders) for value in values)

    return "".join(
        piece
        if piece.startswith(("'", "\\"))
        else POSITIONAL_REFERENCE.sub(operand_text, piece)
        for piece in pieces
    )


def known_text(value, placeholders):
    """An operand as the script reads it, or an unknown variable when only the run decides what it is."""
    pieces = value.split()
    known = not isinstance(value, ExpandedWord) and all(
        placeholder not in value for placeholder in placeholders
    )

    if known and all(POSITIONAL_SAFE_WORD.fullmatch(piece) for piece in pieces):
        return " ".join(pieces)

    return UNKNOWN_VALUE


def make_runs(
    scanner,
    raw,
    bodies=(),
    piped_in=False,
    fed_here=False,
    placeholders=(),
    redirected_in=False,
):
    """The run of one command, then each run inside it, a -c script or a find -exec command."""
    words, launched = strip_wrappers(scanner, raw)

    if "xargs" in launched:
        piped_in = False
        placeholders += (launched["xargs"],) if launched["xargs"] else ()

    call = shell_call(words)
    script = None
    scanned = None

    if call is not None and call.has_string_option:
        appended = "xargs" in launched and not launched["xargs"]
        script = readable_script(
            scanner, call, name_of(words), placeholders, appended
        )
        scanned = call.string if script is None else script

    runs = [
        Run(
            raw=raw,
            words=words,
            bodies=list(bodies),
            piped_in=piped_in,
            fed_here=fed_here,
            shell_unreadable=call is not None
            and (
                fed_here
                or (piped_in and not call.has_string_option)
                or (redirected_in and call.reads_standard_input)
                or (call.has_string_option and script is None)
            ),
        )
    ]
    unclosed = False

    if scanned is not None:
        inner, unclosed = runs_of(
            scanner, scanned, piped_in, fed_here, redirected_in
        )
        runs.extend(inner)

    for sub in find_exec_commands(words) if name_of(words) == "find" else []:
        inner, inner_unclosed = make_runs(
            scanner,
            sub,
            piped_in=piped_in,
            fed_here=fed_here,
            placeholders=placeholders + ("{}",),
            redirected_in=redirected_in,
        )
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


def runs_standard_input_as_code(run):
    """A `.`, `source` or shell file operand that is standard input or a substitution, whose text no guard judged."""
    words = run.words

    while name_of(words) == "builtin":
        words = words[1:]

    name = name_of(words)
    call = shell_call(words)

    if name in SOURCE_COMMANDS:
        operands = words[1:]
    elif call is not None and not call.has_string_option:
        operands = call.operands
    else:
        return False

    operand = operands[0] if operands else ""
    is_substitution = isinstance(operand, ExpandedWord) and "$()" in operand

    path = re.sub("^/+", "/", os.path.normpath(operand)) if operand else ""

    return is_substitution or STANDARD_INPUT_PATH.fullmatch(path) is not None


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

    if runs_standard_input_as_code(run):
        return True

    if name in SHELLS:
        return run.shell_unreadable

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


def hides_deleter(run):
    """A command this guard does not model, given rm, rmdir, unlink or shred as a word, may run it, as `ssh host rm x` does."""
    name = name_of(run.words)

    if not name or name in KNOWN_COMMANDS or INTERPRETER.fullmatch(name):
        return False

    return any(SCANNER.base_name(word) in DELETER_COMMANDS for word in run.words[1:])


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

    if any(hides_deleter(run) for run in runs):
        return "ask", MESSAGES["hidden_deleter"]

    if unclosed or any(is_unknowable(run) for run in runs):
        return "ask", MESSAGES["dynamic"]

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
    scanner = SCANNER
    runs, unclosed = runs_of(scanner, text)
    top_commands, _ = parse(scanner, text)

    if unclosed:
        loose, _ = parse(scanner, text.replace("'", " ").replace('"', " "))
        runs += [
            Run(raw=command.words, words=head_words(scanner, command.words))
            for command in loose
        ]

    decision, reason = delete_verdict(runs, top_commands, unclosed)
    push = pushes_to_main(runs)

    return {
        "push_main": push == "main",
        "push_unsure": push == "unsure",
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
