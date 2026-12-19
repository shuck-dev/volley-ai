#!/usr/bin/env bash
# Adds an untrusted-content directive to a WebSearch or WebFetch result. injection-guard.py holds the logic.
# Always succeeds, and answers {} when python3 is missing: a broken guard must not break a tool call.

set -uo pipefail

command -v python3 >/dev/null || { echo '{}'; exit 0; }

exec python3 -I "$(dirname "$0")/injection-guard.py"
