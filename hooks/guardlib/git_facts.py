"""Facts about the git commands in a run: pushes, rebases, branch creations and what moves HEAD."""

import re

from guardlib.shell_runs import SCANNER, name_of

# An attached -c<key>=<value> or -C<dir> is one option, as is any flag.
GIT_OPTION = re.compile(r"--?[A-Za-z][A-Za-z-]*(=\S+)?|-[cC]\S+")
GIT_VALUE_OPTIONS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}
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
    ["-f", "--force", "-t", "--track", "--no-track", "-q", "--quiet", "--create-reflog", "--no-create-reflog", "-c", "-C", "--copy"]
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
    ["commit", "merge", "cherry-pick", "reset", "pull", "revert", "am", "rebase"]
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

