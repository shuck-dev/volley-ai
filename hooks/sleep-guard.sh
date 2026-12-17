#!/usr/bin/env bash
# Denies a Bash command that runs `sleep`. sleep-guard.py holds the parsing.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/sleep-guard.py"
