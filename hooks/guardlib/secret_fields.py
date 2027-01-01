"""Judges a command that prints one secret field of a key file, for secret-guard.py.

A key with no prefix, printed alone, has no shape for secret-filter.py to find.
"""

import re

from scannerlib.scanner import PIPES, parse
from scannerlib.words import base_name, resolve

from guardlib.secret_dumps import (
    PRINTERS,
    full_path,
    jq_operands,
    protected_file,
    script_and_files,
)

# A field of `env` may be read by name, unless the name reads as a credential.
HARMLESS_NAME = (
    r"(?![A-Za-z0-9_]*(?:AUTH(?!OR)|CRED|PASS|PWD|COOKIE|_PAT(?![A-Za-z])))[A-Za-z_]"
)
ENV_BLOCK = rf'(?<![A-Za-z])env(?![\w-]|\??(?:\.|\[\s*)"?{HARMLESS_NAME})'
# A hyphen after the word makes it part of a longer name.
SECRET_FIELD = re.compile(
    rf"(?:key|token|secret|password|passwd)s?(?![\w-])|authorization|headers|{ENV_BLOCK}",
    re.IGNORECASE,
)
# These filters print names or counts, never values.
NAMES_ONLY = re.compile(
    r"(?:^|\|)\s*(?:keys|keys_unsorted|length|type)\s*$|\bhas\([^)]*\)\s*$"
)
DELETIONS = re.compile(r"\bdel\([^()]*(?:\([^()]*\)[^()]*)*\)|\bkeys(?:_unsorted)?\b")
# After `to_entries`, a bare `.key` is an entry's name.
ENTRY_NAME = re.compile(r"(?<![\w\])?])\.key\b")
ENV_ENTRY_NAMES = re.compile(r"\benv\s*\|\s*to_entries\[\]\s*\|\s*\.key\s*$")
WHOLE_VALUE = re.compile(r'\.value(?!\w|\??\.\w|\??\["?\w)')

# A stage fed by a pipe prints the text when it is one of these, and passes it on otherwise.
TEXT_TOOLS = PRINTERS | {
    "head", "tail", "grep", "egrep", "fgrep", "rg", "jq", "yq", "sed", "awk", "gawk", "mawk",
    "cut", "tr",
}  # fmt: skip
PRINTING_BUILTINS = ("echo", "printf")
SUBSTITUTION = re.compile(r"\$\([^()]*\)")
BRACED_VARIABLE = re.compile(r"\$\{([A-Za-z_]\w*)(?::?[-=?][^{}$()`]*)?\}")
SOURCING = (".", "source")


def without_entry_names(jq_filter):
    """Drops the `.key` of `to_entries`, unless the filter also prints a whole value."""
    before, found, after = jq_filter.partition("to_entries")

    if not found or WHOLE_VALUE.search(after):
        return jq_filter

    return before + found + ENTRY_NAME.sub("", after)


def selectors_of(name, args):
    """The jq filter, grep pattern or script that picks what a command prints."""

    if name in ("jq", "yq"):
        if args[:1] in (["e"], ["eval"]):
            args = args[1:]

        filters = jq_operands(args)[:1]

        return [
            without_entry_names(ENV_ENTRY_NAMES.sub("", DELETIONS.sub("", text)))
            for text in filters
            if not NAMES_ONLY.search(text)
        ]

    if name in ("grep", "egrep", "fgrep", "rg"):
        if any(re.match(r"-[a-zA-Z]*[clLqv]", arg) for arg in args):
            return []

        return script_and_files(args, ("-e", "-f", "-A", "-B", "-C", "-m"))[0]

    edits_in_place = any(arg.startswith(("-i", "--in-place")) for arg in args)

    if name in ("sed", "awk", "gawk", "mawk") and not edits_in_place:
        return script_and_files(args, ("-e", "-f", "-F", "-v"))[0]

    return []


def selects_secret(words):
    """True when a command picks out a field or line named like a secret."""
    selectors = selectors_of(base_name(words[0]), words[1:])

    return any(SECRET_FIELD.search(text) for text in selectors)


def pipelines(commands):
    """The simple commands grouped by the pipes that join them."""
    stages = []

    for command in commands:
        stages.append(command)

        if command.operator not in PIPES:
            yield stages
            stages = []

    if stages:
        yield stages


def is_printed(stages, stage_words, first_index):
    """True when what the selecting stage reads out reaches the session."""

    if any(
        stage.stdout_redirected or stage.group_piped for stage in stages[first_index:]
    ):
        return False

    return all(
        not words or base_name(words[0]) in TEXT_TOOLS
        for words in stage_words[first_index + 1 :]
    )


def pipeline_prints(stages, stage_words, working_directory):
    """The key file whose secret field the pipeline prints, or None."""
    named = [
        protected_file(word, working_directory)
        for stage, words in zip(stages, stage_words)
        for word in words[1:] + stage.inputs
    ]
    found = next((name for name in named if name), None)

    if found is None:
        return None

    for index, words in enumerate(stage_words):
        if words and selects_secret(words) and is_printed(stages, stage_words, index):
            return found

    return None


def prints_variable(words):
    """True for `echo $API_KEY`, `printf` of one, or `printenv API_KEY`."""
    name, args = base_name(words[0]), words[1:]

    if name == "printenv":
        return any(SECRET_FIELD.search(arg) for arg in args)

    return name in PRINTING_BUILTINS and any(
        SECRET_FIELD.search(variable)
        for arg in args
        for variable in re.findall(r"\$\w+", arg)
    )


def echoed_words(command_line):
    """Each word an echo or printf is given, through any `-c` script."""

    for command in parse(command_line):
        words, script = resolve(command.words)

        if script is not None:
            yield from echoed_words(script)
        elif words and base_name(words[0]) in PRINTING_BUILTINS:
            yield from words[1:]


def without_passed_on(command_line):
    """Drops each substitution whose value goes to another command rather than to the session."""
    substitutions = []

    def mark(match):
        substitutions.append(match.group(0))

        return f"__substitution_{len(substitutions) - 1}__"

    marked = SUBSTITUTION.sub(mark, command_line)
    echoed = " ".join(echoed_words(marked))

    for index, substitution in enumerate(substitutions):
        marker = f"__substitution_{index}__"
        marked = marked.replace(marker, substitution if marker in echoed else "passed")

    return marked


def unbraced(match):
    """`$NAME` for a braced secret variable, since the parser drops an unquoted `${...}`."""
    name = match.group(1)

    # The colon keeps text after the brace out of the name.
    return f"${name}:" if SECRET_FIELD.search(name) else match.group(0)


def field_printed_in(command_line, working_directory):
    """The key file whose secret the command line prints, or None."""
    sourced = None
    readable = BRACED_VARIABLE.sub(unbraced, without_passed_on(command_line))

    for stages in pipelines(parse(readable)):
        resolved = [resolve(stage.words) for stage in stages]
        stage_words = [words for words, _ in resolved]

        for _, script in resolved:
            found = script and field_printed_in(script, working_directory)

            if found:
                return found

        first = stage_words[0]

        if len(first) > 1 and first[0] == "cd":
            working_directory = full_path(first[1], working_directory)

        if len(first) > 1 and first[0] in SOURCING:
            sourced = sourced or protected_file(first[1], working_directory)

        alone = len(stages) == 1 and not stages[0].stdout_redirected

        if sourced and alone and first and prints_variable(first):
            return sourced

        found = pipeline_prints(stages, stage_words, working_directory)

        if found:
            return found

    return None
