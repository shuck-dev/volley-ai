"""Asks command-rules.py what a command runs, and trusts only an answer with every key the guards read."""

import json
import os
import subprocess
import sys

RULES_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "command-rules.py"
)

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
