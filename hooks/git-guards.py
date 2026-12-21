#!/usr/bin/env python3
"""Denies a push to main and a badly named branch outside volley-ai and office, a branch cut from anything but main
in every repo, and gates deletes.
command-rules.py judges what runs, and Walk places each git by the repo and directory it runs in.
"""

import json
import os
import re
import subprocess
import sys

DIRECT_TO_MAIN_GIT_DIRS = frozenset(
    {"/home/josh/gamedev/volley-ai/.git", "/home/josh/gamedev/office/.git"}
)
RULES_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "command-rules.py")

PUSH_TO_MAIN = re.compile(
    r"git\s+([^;&|]*\s)?push(\s|\Z)|xargs\s+([^;&|]*\s)?git\s+([^;&|]*\s)?push",
    re.ASCII,
)
GIT_COMMAND = re.compile(r"git\s", re.ASCII)
ALLOWED_START_POINTS = frozenset({"origin/main", "main"})
# Starting from the current branch is the same as naming no start point.
CURRENT_BRANCH_WORDS = frozenset({"HEAD", "@"})

# A command starting with one of these is run by something the walk cannot follow.
UNTRACKED_FIRST_WORDS = frozenset(
    "{ } if then else elif fi while until do done for case esac ! time command builtin exec "
    "eval sh bash zsh dash env xargs popd sudo nohup coproc select function export source . "
    "alias declare typeset readonly local".split()
)

# A git that takes its repository from somewhere other than its directory or its one -C.
REDIRECTED_GIT = re.compile(
    r"GIT_DIR=|GIT_WORK_TREE=|(^|\s)env(\s|\Z)|xargs"
    r"|-c\s*['\"]?(core\.(worktree|bare|gitdir)|include\.path|includeif\.)|--git-dir|--work-tree",
    re.ASCII | re.IGNORECASE,
)
# A -c k=v option sets config only, so it leaves the repository where it was.
CONFIG_OPTION = re.compile(r"-c\s+\S+\s*", re.ASCII)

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

PUSH_MAIN_REASON = "Direct push to main/master is blocked outside volley-ai and office. Push to a feature branch and land via PR."
PUSH_ASK_REASON = "This push may reach main/master outside volley-ai and office (--all, --mirror, a glob or a variable refspec): confirm the branch it pushes."
REBASE_REASON = "git rebase is blocked. Never rebase; merge main in instead (git merge main). If a rebase is genuinely needed, ask Josh."
LINEAR_ID_REASON = "Branch name carries a Linear id (sh-N). The issue number on a branch is the GitHub number, no sh-/gh- prefix: feature/<number>-slug. Rename before creating."
FEATURE_NAME_REASON = "feature/ branch must be feature/<github-issue-number>-slug (e.g. feature/1075-drop-targets). Fix the name before creating."
BRANCH_START_REASON = (
    "Branches are cut from origin/main (trunk-based), never from another branch: a stacked branch carries that "
    "branch's commits into its PR. {why} Run `git fetch origin main && git checkout -b {name} origin/main`, "
    "or `git fetch origin main && git worktree add -b {name} <path> origin/main` for a worktree. "
    "The one exception is a local child, `<parent>--<codename>`, cut from its parent branch and never pushed."
)
CHILD_PUSH_REASON = (
    "A branch whose name contains `--` is a local child of another branch and is never pushed: pushing it would "
    "open a stacked PR. Merge it into its parent and push the parent."
)


def first_path_word(text):
    """The first path word of a command, quotes removed and a leading option skipped."""
    match = PATH_WORD.match(text)

    if not match:
        return ""
    token = match.group(1)

    if len(token) >= 2 and token[0] == token[-1] and token[0] in "\"'":
        return token[1:-1]

    return token


def resolve_dir(base, target):
    """Joins a relative directory word to the base and expands ~, or gives nothing without a base."""

    if target == "~" or target.startswith("~/"):
        target = os.environ.get("HOME", "") + target[1:]

    if not target.startswith("/"):
        target = f"{base}/{target}" if base else ""

    return target


def dir_commits_to_main(directory):
    """True when git in the directory belongs to a repo that commits straight to main."""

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

    return result.returncode == 0 and result.stdout.rstrip("\n") in DIRECT_TO_MAIN_GIT_DIRS


def current_branch(directory):
    """The branch checked out in the directory, or nothing for a detached HEAD or a directory git cannot read."""

    if not directory:
        return ""

    try:
        result = subprocess.run(
            ["git", "-C", directory, "symbolic-ref", "--short", "-q", "HEAD"],
            capture_output=True,
            text=True,
            check=False,
        )
    except (OSError, ValueError):
        return ""

    return result.stdout.strip() if result.returncode == 0 else ""


def git_options_are_followable(text):
    """True when only a leading -C directory sits between git and push."""
    match = GIT_OPTIONS_BEFORE_PUSH.match(text)
    between = CONFIG_OPTION.sub("", match.group(1)) if match else ""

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
    """True when the text holds an expansion or a heredoc the walk cannot resolve."""

    return "$" in text or "`" in text or "<<" in text


class Walk:
    """Walks a command one simple command at a time, counting the gits that match and run outside."""

    def __init__(self, command, pattern, working_directory):
        self.command = command
        self.pattern = pattern
        self.directory = working_directory
        self.matched = 0
        self.records = []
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
        """Moves the walk for a cd or pushd that surely ran here and surely succeeded."""
        backgrounded = self.terminator == "&" and self.terminator_next != "&"

        if "|" in (self.previous_terminator, self.terminator) or backgrounded or has_unresolvable_text(text):
            self.untracked = True

            return
        target = first_path_word(text.split(cd_word, 1)[1]) or os.environ.get("HOME", "")
        moved = resolve_dir(self.directory, target)

        # A directory that does not exist means the cd failed, and the next command ran where it was.
        self.directory = moved if moved and os.path.isdir(moved) else ""

    def consume(self):
        """Judges one simple command, moving the directory for a cd or counting a match by its repo."""
        text = self.segment
        self.segment = ""
        words = text.split()
        first_word = words[0] if words else ""

        if first_word in UNTRACKED_FIRST_WORDS or "=" in first_word or "<<" in without_quoted_text(text):
            self.untracked = True
        cd_match = CD_COMMAND.match(text)

        if cd_match:
            self.change_directory(text, cd_match.group(1))
            self.previous_terminator = self.terminator

            return
        self.previous_terminator = self.terminator

        if not self.pattern.search(text):
            return
        self.matched += 1
        directory = self.git_directory(text)
        self.records.append((text, directory))

        if not dir_commits_to_main(directory):
            self.outside += 1

    def git_directory(self, text):
        """The directory this git runs in, or nothing when the walk cannot vouch for it."""
        directory = self.directory
        option = GIT_DIRECTORY_OPTION.match(text)

        if option and option.group(1):
            target = first_path_word(option.group(1))
            directory = "" if has_unresolvable_text(target) else resolve_dir(self.directory, target)

        if (
            self.untracked
            or REDIRECTED_GIT.search(text)
            or not git_options_are_followable(text)
            or len(DIRECTORY_OPTION.findall(text)) > 1
        ):
            return ""

        return directory


def every_branch_creation_runs_in_a_main_repo(command, working_directory):
    """True when the walk found a branch creation and every one runs in a repo that commits to main."""
    found = False

    for text, directory in Walk(command, GIT_COMMAND, working_directory).run().records:
        facts = command_rules(text)

        if facts and facts["branch_creations"]:
            found = True

            if not dir_commits_to_main(directory):
                return False

    return found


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
    required = ("push_main", "rebase", "branch_names", "branch_creations", "head_moves", "tip_changes", "push_refspecs")
    valid = (
        isinstance(rules, dict)
        and all(key in rules for key in required)
        and isinstance(rules.get("delete"), dict)
        and "decision" in rules["delete"]
    )

    return rules if valid else None


def pushes_outside_main_repos(command, working_directory):
    """True when a push runs outside the main repos, or the walk found none to vouch for."""
    walk = Walk(command, PUSH_TO_MAIN, working_directory).run()

    return walk.outside > 0 or walk.matched == 0


def bad_branch_name(name):
    if LINEAR_ID.search(name.lower()):
        return LINEAR_ID_REASON

    if name.startswith("feature/") and not FEATURE_BRANCH.match(name):
        return FEATURE_NAME_REASON

    return None


def is_main_based(name):
    return name in ALLOWED_START_POINTS


def starts_at_head(creation):
    return creation["start"] in (None, *CURRENT_BRANCH_WORDS)


def start_is_readable_and_stacked(creation):
    """True when the creation names a start point that is not main, not its own parent and not unreadable."""
    start = creation["start"]
    name = creation["name"]

    if starts_at_head(creation) or is_main_based(start) or has_unresolvable_text(start):
        return False
    is_child_of_start = name.startswith(f"{start}--") and len(name) > len(start) + 2

    return not is_child_of_start


def stacked_reason(creation):
    return BRANCH_START_REASON.format(why=f"This one starts at {creation['start']}.", name=creation["name"])


def current_branch_reason(creation, branch):
    why = f"With no start point it starts at the current branch, {branch}."

    return BRANCH_START_REASON.format(why=why, name=creation["name"])


def names_child_branch(pushes):
    """True when a push names a branch with `--` in it, as a source or a destination."""

    return any("--" in refspec for refspecs in pushes for refspec in refspecs)


class HeadTracker:
    """Per directory, the branch HEAD is on and whether its tip is still main, as the command runs."""

    def __init__(self):
        self.names = {}
        self.at_main = {}

    def branch(self, directory):
        if directory not in self.names:
            self.names[directory] = current_branch(directory)
            self.at_main[directory] = self.names[directory] == "main"

        return self.names[directory]

    def tip_is_main(self, directory):
        self.branch(directory)

        return self.at_main[directory]

    def move_to(self, directory, name, tip_is_main):
        self.names[directory] = name
        self.at_main[directory] = tip_is_main

    def write_tip(self, directory):
        if self.branch(directory) != "main":
            self.at_main[directory] = False


def pushes_head_of_child(refspecs, head):
    """True when a push sends HEAD, by naming it or naming nothing, while HEAD is a `--` child."""
    sources = [refspec.lstrip("+").split(":")[0] for refspec in refspecs]

    return (not refspecs or any(source in CURRENT_BRANCH_WORDS for source in sources)) and "--" in head


def creation_tip_is_main(creation, directory, heads):
    return is_main_based(creation["start"]) or (starts_at_head(creation) and heads.tip_is_main(directory))


def segment_reason(facts, directory, heads):
    """The deny reason for one git segment judged in its own directory against HEAD as it stands, moving HEAD on."""

    for creation in facts["branch_creations"]:
        head = heads.branch(directory)

        if starts_at_head(creation) and head != "" and not heads.tip_is_main(directory):
            return current_branch_reason(creation, head)

        if creation["moves_head"]:
            heads.move_to(directory, creation["name"], creation_tip_is_main(creation, directory, heads))

    for name in facts["head_moves"]:
        heads.move_to(directory, name, name == "main")

    if facts["tip_changes"]:
        heads.write_tip(directory)

    for refspecs in facts["push_refspecs"]:
        if pushes_head_of_child(refspecs, heads.branch(directory)):
            return CHILD_PUSH_REASON

    return None


def branch_rule_reason(rules, command, working_directory):
    """The deny reason from the branch-start and child-push rules, each git segment judged in turn."""
    creations = rules["branch_creations"]

    for creation in creations:
        if start_is_readable_and_stacked(creation):
            return stacked_reason(creation)

    if names_child_branch(rules["push_refspecs"]):
        return CHILD_PUSH_REASON

    if not creations and not rules["push_refspecs"]:
        return None
    heads = HeadTracker()

    for text, directory in Walk(command, GIT_COMMAND, working_directory).run().records:
        facts = command_rules(text)
        reason = segment_reason(facts, directory, heads) if facts else None

        if reason:
            return reason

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

    # A push to main outside volley-ai and office is denied, and one that may reach main asks.
    push_ask = ""

    if (rules["push_main"] is True or rules.get("push_unsure") is True) and pushes_outside_main_repos(command, working_directory):
        if rules["push_main"] is True:
            return verdict("deny", PUSH_MAIN_REASON)
        push_ask = PUSH_ASK_REASON

    # command-rules.py leaves out --abort and --quit, the way out of a rebase in progress.
    if rules["rebase"] is True:
        return verdict("deny", REBASE_REASON)

    # A Linear id in a branch name leaks a private id, and volley-ai and office have no convention.
    if rules["branch_names"] and not every_branch_creation_runs_in_a_main_repo(command, working_directory):
        for name in rules["branch_names"]:
            reason = bad_branch_name(name)

            if reason:
                return verdict("deny", reason)

    # The branch rule covers volley-ai and office too: trunk-based work cuts every branch from main.
    reason = branch_rule_reason(rules, command, working_directory)

    if reason:
        return verdict("deny", reason)

    if rules.get("block"):
        return verdict("deny", rules["block"])

    # A zz scratch rm alone is allowed, a chained rm or rm -rf is denied, and any other delete asks.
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
    except Exception:  # noqa: BLE001
        # Fails open so a parser bug never blocks a command.
        answer = None

    print(json.dumps(answer) if answer else "{}")


if __name__ == "__main__":
    main()
