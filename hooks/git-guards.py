#!/usr/bin/env python3
"""Denies shell commands the swarm must not run, which hooks/README.md lists.

command-rules.py parses the command the way a shell would and judges what runs, so a quoted string, a comment or a message is data.
This script adds the two rules that depend on where git runs: a push to main and a branch name.
A directory walk reads the command one simple command at a time and works out which repo each git targets.
plugins/git-guards.js walkCommands is the walk's twin: change them together.
A script that fails answers nothing, and the command is allowed.
"""

import json
import os
import re
import subprocess
import sys

VOLLEY_AI_GIT_DIR = "/home/josh/gamedev/volley-ai/.git"
RULES_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "command-rules.py")

PUSH_TO_MAIN = re.compile(
    r"git\s+([^;&|]*\s)?push(\s|\Z)|xargs\s+([^;&|]*\s)?git\s+([^;&|]*\s)?push",
    re.ASCII,
)
BRANCH_CREATE = re.compile(
    r"git\s+([^;&|]*\s)?(checkout\s+-b|switch\s+-c|branch|worktree\s+add\s+-b)\s+\S+",
    re.ASCII,
)

# A command starting with one of these is run by something the walk cannot follow.
UNTRACKED_FIRST_WORDS = frozenset(
    "{ } if then else elif fi while until do done for case esac ! time command builtin exec "
    "eval sh bash zsh dash env xargs popd sudo nohup coproc select function export source . "
    "alias declare typeset readonly local".split()
)

# A git that takes its repository from somewhere other than its directory or its one -C.
REDIRECTED_GIT = re.compile(
    r"GIT_DIR=|GIT_WORK_TREE=|(^|\s)env(\s|\Z)|xargs|\s-c|--git-dir|--work-tree", re.ASCII
)

CD_COMMAND = re.compile(r"\s*(cd|pushd)(\s|\Z)", re.ASCII)
FUNCTION_NAME = re.compile(r"\s*[A-Za-z_][A-Za-z0-9_]*\s*\Z", re.ASCII)
PATH_WORD = re.compile(
    r"""\s*(?:-[-A-Za-z0-9]+\s+)*("[^"]*"|'[^']*'|[^\s;&|()]+)""", re.ASCII
)
GIT_DIRECTORY_OPTION = re.compile(r".*git\s+-C\s+(.*)", re.ASCII | re.DOTALL)
GIT_OPTIONS_BEFORE_PUSH = re.compile(r".*git\s+((?:\S+\s+)*)push(?:\s.*)?\Z", re.ASCII | re.DOTALL)
SINGLE_DIRECTORY_OPTION = re.compile(r"-C\s+\S+\s*\Z", re.ASCII)
DIRECTORY_OPTION = re.compile(r"\s-C\s", re.ASCII)
LINEAR_ID = re.compile(r"sh-[0-9]")
FEATURE_BRANCH = re.compile(r"feature/[0-9]+(-[0-9]+)*-")

PUSH_MAIN_REASON = "Direct push to main/master on the game repo is blocked. Push to a feature branch and land via PR."
PUSH_ASK_REASON = "This push may reach main/master on the game repo (--all, --mirror, a glob or a variable refspec): confirm the branch it pushes."
REBASE_REASON = "git rebase is blocked. Never rebase; merge main in instead (git merge main). If a rebase is genuinely needed, ask Josh."
LINEAR_ID_REASON = "Branch name carries a Linear id (sh-N). The issue number on a branch is the GitHub number, no sh-/gh- prefix: feature/<number>-slug. Rename before creating."
FEATURE_NAME_REASON = "feature/ branch must be feature/<github-issue-number>-slug (e.g. feature/1075-drop-targets). Fix the name before creating."


def first_path_word(text):
    """The first token of a command word list, quotes removed. A leading option (cd -P) is skipped."""
    match = PATH_WORD.match(text)

    if not match:
        return ""
    token = match.group(1)

    if len(token) >= 2 and token[0] == token[-1] and token[0] in "\"'":
        return token[1:-1]

    return token


def resolve_dir(base, target):
    """A directory word against the directory it is read from: ~ expands, a relative path joins the base.

    With no base to join, a relative path resolves to nothing, which stands for an unknown directory.
    """

    if target == "~" or target.startswith("~/"):
        target = os.environ.get("HOME", "") + target[1:]

    if not target.startswith("/"):
        target = f"{base}/{target}" if base else ""

    return target


def dir_is_volley_ai(directory):
    """git runs in a directory: only a repo whose git directory is exactly volley-ai's counts.

    The common directory names the repo, so a linked worktree of volley-ai counts and its own path does not matter.
    An unknown directory is outside, and so is a clone that merely carries the name.
    """

    if not directory:
        return False

    try:
        result = subprocess.run(
            ["git", "-C", directory, "rev-parse", "--path-format=absolute", "--git-common-dir"],
            capture_output=True,
            text=True,
            check=False,
        )
    # A git that cannot run leaves the directory unknown, which counts as outside.
    except (OSError, ValueError):
        return False

    return result.returncode == 0 and result.stdout.rstrip("\n") == VOLLEY_AI_GIT_DIR


def git_options_are_followable(text):
    """Between git and push only a single leading -C <dir> is followed. Any other option may point git elsewhere."""
    match = GIT_OPTIONS_BEFORE_PUSH.match(text)
    between = match.group(1) if match else ""

    return between.strip() == "" or bool(SINGLE_DIRECTORY_OPTION.match(between.lstrip()))


def without_quoted_text(text):
    """The text with every quoted span and backslash escape removed."""
    kept = []
    quote = ""
    escaped = False

    for char in text:
        if escaped:
            escaped = False
        elif quote:
            quote = "" if char == quote else quote
        elif char == "\\":
            escaped = True
        elif char in "'\"":
            quote = char
        else:
            kept.append(char)

    return "".join(kept)


def has_unresolvable_text(text):
    """True when a command's text holds something the walk cannot resolve: an expansion or a heredoc."""

    return "$" in text or "`" in text or "<<" in text


class Walk:
    """Reads a command one simple command at a time, in order, so each git is judged where it runs.

    Quotes and backslashes keep their text in one command, and ( ) scope a cd to its subshell.
    A construct it cannot follow marks the rest untracked, and every git after it counts as outside.
    `matched` counts the commands matching the pattern, `outside` those running outside volley-ai.
    """

    def __init__(self, command, pattern, working_directory):
        self.command = command
        self.pattern = pattern
        self.directory = working_directory
        self.matched = 0
        self.outside = 0
        self.untracked = False
        self.segment = ""
        self.terminator = ""
        self.terminator_next = ""
        self.previous_terminator = ""
        self.saved_directories = []

    def run(self):
        quote = ""
        position = 0

        while position < len(self.command):
            char = self.command[position]
            next_char = self.command[position + 1 : position + 2]

            if quote:
                self.segment += char

                if char == quote:
                    quote = ""
            else:
                self.terminator = char
                self.terminator_next = next_char

                if char in "'\"":
                    quote = char
                    self.segment += char
                elif char == "\\":
                    self.segment += char + next_char
                    position += 1
                elif char in ";&|\n":
                    self.consume()
                elif char == "(":
                    self.open_subshell(next_char)
                elif char == ")":
                    self.close_subshell()
                else:
                    self.segment += char
            position += 1

        # A quote left open swallowed the rest of the command, so what ran after it is unknown.
        if quote:
            self.untracked = True
        self.terminator = ""
        self.terminator_next = ""
        self.consume()

        return self

    def open_subshell(self, next_char):
        # name() defines a function whose body runs later, somewhere the walk does not look.
        if FUNCTION_NAME.match(self.segment) and next_char == ")":
            self.untracked = True
        self.consume()
        self.saved_directories.append(self.directory)

    def close_subshell(self):
        self.consume()

        if self.saved_directories:
            self.directory = self.saved_directories.pop()

    def change_directory(self, text, cd_word):
        """Moves the walk for one cd or pushd, which only counts when it surely ran in this shell and surely succeeded."""
        backgrounded = self.terminator == "&" and self.terminator_next != "&"

        if "|" in (self.previous_terminator, self.terminator) or backgrounded or has_unresolvable_text(text):
            self.untracked = True

            return
        target = first_path_word(text.split(cd_word, 1)[1]) or os.environ.get("HOME", "")
        moved = resolve_dir(self.directory, target)

        # A directory that does not exist means the cd failed, and the next command ran where it was.
        self.directory = moved if moved and os.path.isdir(moved) else ""

    def consume(self):
        """Judges one simple command.

        A cd or pushd moves the directory the rest of the command runs in.
        A command matching the pattern is counted by the repo its own git targets (-C, else that directory).
        """
        text = self.segment
        self.segment = ""
        words = text.split()
        first_word = words[0] if words else ""

        if first_word in UNTRACKED_FIRST_WORDS or "=" in first_word or "<<" in without_quoted_text(text):
            self.untracked = True
        cd = CD_COMMAND.match(text)

        if cd:
            self.change_directory(text, cd.group(1))
            self.previous_terminator = self.terminator

            return
        self.previous_terminator = self.terminator

        if not self.pattern.search(text):
            return
        self.matched += 1

        if self.runs_outside(text):
            self.outside += 1

    def runs_outside(self, text):
        directory = self.directory
        option = GIT_DIRECTORY_OPTION.match(text)

        if option and option.group(1):
            target = first_path_word(option.group(1))
            directory = "" if has_unresolvable_text(target) else resolve_dir(self.directory, target)

        return (
            self.untracked
            or bool(REDIRECTED_GIT.search(text))
            or not git_options_are_followable(text)
            or len(DIRECTORY_OPTION.findall(text)) > 1
            or not dir_is_volley_ai(directory)
        )


def is_volley_ai(command, working_directory):
    """Every git of the branch-creating kind runs in volley-ai, and the walk found one.

    A creation it cannot find is not vouched for.
    """
    walk = Walk(command, BRANCH_CREATE, working_directory).run()

    return walk.outside == 0 and walk.matched > 0


def command_rules(command):
    """command-rules.py's verdict for the command, or None when it answers nothing usable."""
    try:
        result = subprocess.run(
            [sys.executable, RULES_PATH],
            input=command,
            capture_output=True,
            text=True,
            check=False,
        )
        rules = json.loads(result.stdout) if result.returncode == 0 else None
    except (OSError, ValueError):
        return None
    required = ("push_main", "rebase", "branch_names")
    valid = (
        isinstance(rules, dict)
        and all(key in rules for key in required)
        and isinstance(rules.get("delete"), dict)
        and "decision" in rules["delete"]
    )

    return rules if valid else None


def pushes_outside_volley_ai(command, working_directory):
    """A push the walk did not find (an unbalanced quote) is not vouched for."""
    walk = Walk(command, PUSH_TO_MAIN, working_directory).run()

    return walk.outside > 0 or walk.matched == 0


def bad_branch_name(name):
    if LINEAR_ID.search(name.lower()):
        return LINEAR_ID_REASON

    if name.startswith("feature/") and not FEATURE_BRANCH.match(name):
        return FEATURE_NAME_REASON

    return None


def verdict(decision, reason):
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": decision,
            "permissionDecisionReason": reason,
        }
    }


def judge(command, working_directory):
    """The hook's answer for one command: a verdict, or None to allow."""
    rules = command_rules(command)

    if rules is None:
        return None

    # block-direct-push-to-main on the game repo only, not volley-ai.
    # Each push is judged by the repo its own git runs in, which the walk reads.
    # A push that may reach main (--all, a glob or a variable refspec) asks after the denies below.
    push_ask = ""

    if (rules["push_main"] is True or rules.get("push_unsure") is True) and pushes_outside_volley_ai(command, working_directory):
        if rules["push_main"] is True:
            return verdict("deny", PUSH_MAIN_REASON)
        push_ask = PUSH_ASK_REASON

    # never-rebase: command-rules.py leaves --abort and --quit out, the escape hatch from a rebase in progress.
    if rules["rebase"] is True:
        return verdict("deny", REBASE_REASON)

    # branch-name guard: a Linear id (sh-N) leaks a private id onto a public surface.
    # volley-ai pushes to main and has no branch convention, so exempt it.
    if rules["branch_names"] and not is_volley_ai(command, working_directory):
        for name in rules["branch_names"]:
            reason = bad_branch_name(name)

            if reason:
                return verdict("deny", reason)

    # gh pr close, PR and issue comments and reviews, comment endpoints of gh api, and git commit --no-verify or -n.
    if rules.get("block"):
        return verdict("deny", rules["block"])

    # The delete rules: rm, the other deleters, and a command word that cannot be known before it runs.
    # Allow is the zz scratch rm alone.
    # A mixed line asks, so the prompt comes from this hook and no settings ask rule is needed.
    # The denies are a chained rm and rm -rf. Everything else that deletes only asks.
    decision = rules["delete"]["decision"]
    reason = rules["delete"].get("reason") or ""

    if decision == "deny":
        return verdict("deny", reason)

    if push_ask:
        return verdict("ask", push_ask)

    if decision in ("allow", "ask"):
        return verdict(decision, reason)

    return None


def main():
    try:
        payload = json.load(sys.stdin)
        command = (payload.get("tool_input") or {}).get("command") or ""
        working_directory = payload.get("cwd") or ""
        answer = judge(command, working_directory) if payload.get("tool_name") == "Bash" and command else None
    # Fails open so a parser bug never blocks a command.
    except Exception:  # noqa: BLE001
        answer = None

    print(json.dumps(answer) if answer else "{}")


if __name__ == "__main__":
    main()
