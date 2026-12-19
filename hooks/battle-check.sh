#!/usr/bin/env bash
# Blocks the stop once per PR when a PR opened this session has no reviewer out. battle-check.py holds the matching.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/battle-check.py"
