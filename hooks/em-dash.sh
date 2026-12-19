#!/usr/bin/env bash
# Bans U+2014 and the spaced-hyphen connector on prose surfaces. em-dash.py holds the scanning.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/em-dash.py"
