#!/usr/bin/env bash
# Denies a project runner whose output is piped into another command. runner-pipe-guard.py holds the parsing.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/runner-pipe-guard.py"
