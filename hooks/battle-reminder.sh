#!/usr/bin/env bash
# After a successful `gh pr create`, tells the dispatcher to battle the PR. battle-reminder.py holds the logic.
# Fails quiet when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || exit 0

exec python3 -I "$(dirname "$0")/battle-reminder.py"
