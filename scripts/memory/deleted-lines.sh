#!/usr/bin/env bash
# Prints the sentences each golden bank commit removed.
# Usage: deleted-lines.sh <commit>...
exec python3 "$(dirname "$0")/deleted_sentences.py" "$@"
