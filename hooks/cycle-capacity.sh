#!/usr/bin/env bash
# Gates a Linear issue save into a full future cycle. cycle-capacity.py holds the logic.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/cycle-capacity.py"
