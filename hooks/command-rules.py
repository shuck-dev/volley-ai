#!/usr/bin/env python3
"""Judges a Bash command by what it runs, for git-guards.py and plugins/git-guards.js.

Reads the command on stdin and prints one JSON object:
  push_main      a `git push <remote> main|master` runs, unless --force or --delete
  push_unsure    a push that may reach main, as with --all, a glob or a variable refspec
  rebase         a `git rebase` runs, other than --abort or --quit
  branch_names   the names of the branches a git command creates
  branch_creations  one {name, start, worktree, moves_head} per branch a git command creates, start being its start point or null
  head_moves     the branch each `git checkout` or `git switch` of an existing branch moves HEAD to
  tip_changes    how many git commands in the run write to the current branch (commit, merge, cherry-pick, reset, pull and the like)
  push_refspecs  the refspec words after the remote of each `git push`, leaving out refspecs that delete
  block          the reason a gh or git commit rule denies, or null
  delete         {"decision": "none" | "allow" | "ask" | "deny", "reason": text}

The parsing is runner-pipe-guard.py's scanner, loaded from its file so every guard splits a command line the same way.
Only real command words and arguments count, after the scanner removes quotes, so `'rm' foo`, `\\rm foo` and `r''m foo` are rm.
A commit message, a grep pattern, echo text, a comment, a heredoc body fed to cat and a redirection such as >/dev/null are data.
A `-c` string, a find -exec command and text piped into a shell are read too, but a command word the guard cannot resolve is let through.
An input the script cannot handle prints nothing and exits 1, so the caller fails open.
"""

import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.delete_facts import delete_verdict
from guardlib.git_facts import (
    branch_creations,
    branch_names,
    git_args,
    head_moves,
    push_refspecs,
    pushes_to_main,
    rebases,
    runs_git,
    tip_changes,
)
from guardlib.shell_runs import SCANNER, Run, head_words, name_of, parse, runs_of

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

    decision, reason = delete_verdict(runs, top_commands)
    push = pushes_to_main(runs)

    return {
        "push_main": push == "main",
        "push_unsure": push == "unsure",
        "rebase": rebases(runs),
        "branch_names": branch_names(runs),
        "branch_creations": branch_creations(runs),
        "head_moves": head_moves(runs),
        "tip_changes": tip_changes(runs),
        "push_refspecs": push_refspecs(runs),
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
