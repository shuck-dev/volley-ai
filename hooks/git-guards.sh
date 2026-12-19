#!/usr/bin/env bash
# Denies shell commands the swarm must not run, which hooks/README.md lists. git-guards.py holds the rules.
# Fails open when python3 is missing.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/git-guards.py"
