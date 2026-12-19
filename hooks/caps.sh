#!/usr/bin/env bash
# Output-length caps on Linear bodies, synthesis verdicts and reviewer inline comments. caps.py holds the logic.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/caps.py"
