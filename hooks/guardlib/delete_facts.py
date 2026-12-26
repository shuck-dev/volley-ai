"""Judges the commands in a run that delete: rm, find -delete, git clean, rsync and inline code."""

import os
import re

from guardlib.git_facts import git_args
from guardlib.shell_runs import SHELLS, name_of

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
INTERPRETER = re.compile(r"(python[0-9.]*|node(js)?|deno|bun|ruby|perl)")
SAFE_WORD = re.compile(r"[A-Za-z0-9_./*?~=+,@:%-]*")
# Scratch a minion makes for itself: a path inside a worktree or a session scratchpad, never the root of either.
WORKTREE_SCRATCH = re.compile(r"/home/josh/gamedev/volley-worktrees/[^/]+/.+")
SCRATCHPAD_SCRATCH = re.compile(r"/tmp/claude-1000/(?:[^/]+/)+scratchpad/.+")
SCRATCH_RM_FLAGS = re.compile(r"-[rRviI]+")
UNRESOLVED_PATH_PART = re.compile(r"[*?~$`\[\]{}]")
DELETER_NAMES = {"rmdir", "unlink", "shred"}
DELETER_COMMANDS = DELETER_NAMES | {"rm"}

DELETE_MESSAGES = {
    "scratch_mixed": "rm of scratch files shares the line with another command. Run the rm on its own, in a separate step.",
    "scratch_redirected": "rm of scratch files shares the line with a redirect, which can empty another file. Run the rm without it.",
    "chained": "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step.",
    "recursive_force": "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh.",
    "deleter": "A deleting command (rm, rmdir, unlink, shred, find -delete) runs only as a plain rm of zz-named files or of files in the session scratchpad named by absolute path, or as an rm -r, without -f, of a folder whose name starts with zz in a worktree or scratchpad named by absolute path. Remove a tracked file with git rm. For anything else, tell Josh in chat what needs deleting and why, give the command to run with !, and carry on with other work.",
    "other_deleter": "git clean, rsync that removes files, a move into /dev/null, inline code that deletes, and text piped into a shell are refused. Save piped text to a file and read it before running it. If a delete is needed, tell Josh in chat, give the command to run with !, and carry on with other work.",
    "scratch_only": "rm of scratch files only (zz-named, or in the session scratchpad): allowed without a prompt.",
}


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


def is_scratchpad_path(word):
    """An absolute path inside a session scratchpad, still inside one once symlinks resolve."""

    if UNRESOLVED_PATH_PART.search(word) or ".." in word.split("/"):
        return False

    return bool(SCRATCHPAD_SCRATCH.fullmatch(word) and SCRATCHPAD_SCRATCH.fullmatch(os.path.realpath(word)))


def is_scratch_file_rm(command):
    """A plain rm of scratch files, each zz-named or in a session scratchpad, with no recursion."""
    words = command.words

    if words[:1] != ["rm"]:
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

        if "zz" not in word.rsplit("/", 1)[-1] and not is_scratchpad_path(word):
            return False

        targets += 1

    return targets > 0


def is_in_scratch_root(path):
    return bool(WORKTREE_SCRATCH.fullmatch(path) or SCRATCHPAD_SCRATCH.fullmatch(path))


def is_scratch_target(word):
    """An absolute zz-named path inside a worktree or scratchpad, still inside one once symlinks resolve."""

    if UNRESOLVED_PATH_PART.search(word) or not word.startswith("/") or ".." in word.split("/"):
        return False

    if not word.rsplit("/", 1)[-1].startswith("zz") or not is_in_scratch_root(word):
        return False
    resolved = os.path.realpath(word)

    return resolved.rsplit("/", 1)[-1].startswith("zz") and is_in_scratch_root(resolved)


def is_scratch_recursive_rm(command):
    """A recursive rm, without force, of zz-named scratch paths: every target a scratch target."""
    words = command.words

    if words[:1] != ["rm"]:
        return False
    options = []
    targets = []

    for word in words[1:]:
        if targets or not word.startswith("-") or word == "-" or word == "--":
            targets.append(word)
        else:
            options.append(word)

    if "--" in targets:
        return False
    recursive = any(
        word == "--recursive" or (SCRATCH_RM_FLAGS.fullmatch(word) and any(letter in "rR" for letter in word))
        for word in options
    )
    plain = all(
        word in ("--recursive", "--verbose") or SCRATCH_RM_FLAGS.fullmatch(word) for word in options
    )

    return recursive and plain and bool(targets) and all(is_scratch_target(word) for word in targets)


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


def delete_verdict(text, runs, top_commands):
    rm_runs = [run for run in runs if name_of(run.words) == "rm"]
    # A recursive scratch rm counts only when it is the whole line, so a chain around it is still a chain.
    scratch_commands = [
        command
        for command in top_commands
        if is_scratch_file_rm(command) or (len(top_commands) == 1 and is_scratch_recursive_rm(command))
    ]

    if rm_runs and len(scratch_commands) == len(rm_runs):
        # A redirect anywhere on the line can empty a file outside the scratch, even one with no command of its own.
        if "<" in text or ">" in text:
            return "deny", DELETE_MESSAGES["scratch_redirected"]

        if len(scratch_commands) == len(top_commands):
            return "allow", DELETE_MESSAGES["scratch_only"]

        return "deny", DELETE_MESSAGES["scratch_mixed"]

    if rm_runs and len(top_commands) > 1:
        return "deny", DELETE_MESSAGES["chained"]

    for run in rm_runs:
        recursive, force = rm_flags(run.words)

        if recursive and force:
            return "deny", DELETE_MESSAGES["recursive_force"]

    if any(is_deleter(run) for run in runs):
        return "deny", DELETE_MESSAGES["deleter"]

    if any(is_other_deleter(run) for run in runs):
        return "deny", DELETE_MESSAGES["other_deleter"]

    return "none", ""
