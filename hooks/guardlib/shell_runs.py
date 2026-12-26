"""Reads a command line into the commands that run: wrappers, shell strings and find -exec followed."""

import importlib.util
import os
import re
from dataclasses import dataclass, field

SCANNER_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "runner-pipe-guard.py"
)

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
            super().finish(builder, operator)

            if len(self.commands) > before:
                self.commands[-1].fed_here = self.fed_here
                # The scanner notes a closing `&>file` only as it finishes the command.
                self.commands[-1].redirected = self.redirected or self.commands[-1].stdout_redirected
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
