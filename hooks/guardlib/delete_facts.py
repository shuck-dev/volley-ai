"""Judges the commands in a run that delete: rm, find -delete, git clean, rsync and inline code."""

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
DELETER_NAMES = {"rmdir", "unlink", "shred"}
DELETER_COMMANDS = DELETER_NAMES | {"rm"}

DELETE_MESSAGES = {
    "zz_mixed": "rm of zz-named scratch files shares the line with another command: confirm the whole line.",
    "chained": "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step.",
    "recursive_force": "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh.",
    "deleter": "A deleting command (rm, rmdir, unlink, shred, find -delete) that is not a plain zz-named scratch rm: confirm what it deletes.",
    "other_deleter": "git clean, rsync that removes files, a move into /dev/null, inline code that deletes, or text piped into a shell that runs it: confirm what it runs.",
    "zz_only": "rm of zz-named scratch files only (no recursion): allowed without a prompt.",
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
            return "allow", DELETE_MESSAGES["zz_only"]

        return "ask", DELETE_MESSAGES["zz_mixed"]

    if rm_runs and len(top_commands) > 1:
        return "deny", DELETE_MESSAGES["chained"]

    for run in rm_runs:
        recursive, force = rm_flags(run.words)

        if recursive and force:
            return "deny", DELETE_MESSAGES["recursive_force"]

    if any(is_deleter(run) for run in runs):
        return "ask", DELETE_MESSAGES["deleter"]

    if any(is_other_deleter(run) for run in runs):
        return "ask", DELETE_MESSAGES["other_deleter"]

    return "none", ""
