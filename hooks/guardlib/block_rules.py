"""The gh and git commit rules that deny outright: a PR close, a comment post and a commit that skips hooks."""

import re

from guardlib.git_facts import git_args, runs_git
from guardlib.shell_runs import name_of

GH_VALUE_OPTIONS = {"-R", "--repo"}
API_WRITE_FLAGS = {"-f", "-F", "--field", "--raw-field", "--method"}
COMMENT_ENDPOINT = re.compile(r"/(comments|reviews|replies)([/?]|$)")

MESSAGES = {
    "pr_close": "gh pr close is blocked. Josh closes and merges challenges. If a PR should be superseded, tell Josh and let him close it.",
    "no_verify": "git commit --no-verify is blocked. Pre-commit hooks (gdlint, gdformat, gut) must run. Fix the failures instead of bypassing them.",
    "comment": "Posting PR/issue comments is blocked. Comments and reviews are for humans; report findings to Josh in chat instead.",
    "api_comment": "Posting to a comments/reviews/replies endpoint via gh api is blocked. Comments and reviews are for humans; report findings to Josh in chat instead.",
}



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

