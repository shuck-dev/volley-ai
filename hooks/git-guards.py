#!/usr/bin/env python3
"""Denies a push to main and a badly named branch outside volley-ai and office, a branch cut from anything but main
in every repo, and gates deletes.
command-rules.py judges what runs, and Walk places each git by the repo and directory it runs in.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from guardlib.branch_rules import (
    bad_branch_name,
    branch_rule_reason,
    every_branch_creation_runs_in_a_main_repo,
)
from guardlib.rules_client import command_rules
from guardlib.walk import pushes_outside_main_repos

PUSH_MAIN_REASON = "Direct push to main/master is blocked outside volley-ai and office. Push to a feature branch and land via PR."
PUSH_ASK_REASON = "This push may reach main/master outside volley-ai and office (--all, --mirror, a glob or a variable refspec): confirm the branch it pushes."
REBASE_REASON = "git rebase is blocked. Never rebase; merge main in instead (git merge main). If a rebase is genuinely needed, ask Josh."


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
