"""The branch rules: a branch name's shape, where a branch is cut from, and a `--` child that stays local."""

import re

from guardlib.quoted_text import has_unresolvable_text
from guardlib.rules_client import command_rules
from guardlib.walk import (
    GIT_COMMAND,
    Walk,
    current_branch,
    dir_commits_to_main,
)

ALLOWED_START_POINTS = frozenset({"origin/main", "main"})
# Starting from the current branch is the same as naming no start point.
CURRENT_BRANCH_WORDS = frozenset({"HEAD", "@"})
LINEAR_ID = re.compile(r"sh-[0-9]")
FEATURE_BRANCH = re.compile(r"feature/[0-9]+(-[0-9]+)*-")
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
