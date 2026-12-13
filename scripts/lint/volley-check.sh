#!/usr/bin/env bash
# Runs a volley code-style check on volley-ai files, so each rule keeps one implementation.
# usage: volley-check.sh CHECK FILE...
# CHECK is the name of a script under volley's .ci/, codespell or ruff.
# VOLLEY_REPO points at another volley checkout, to try a checker before it merges.
set -euo pipefail

volley_repo="${VOLLEY_REPO:-/home/josh/gamedev/volley}"
check="${1:?usage: volley-check.sh CHECK FILE...}"
shift

run_codespell() {
  command -v codespell >/dev/null || { echo "codespell not installed, skipping" >&2; return 0; }

  codespell --config "$volley_repo/.codespellrc" "$@"
}

run_ruff() {
  local ruff_command=(ruff)

  if ! command -v ruff >/dev/null; then
    command -v uvx >/dev/null || { echo "ruff and uvx not installed, skipping" >&2; return 0; }

    ruff_command=(uvx "$(sed -n 's/^ruff==/ruff@/p' "$volley_repo/requirements-lint.txt")")
  fi

  "${ruff_command[@]}" check --config "$volley_repo/ruff.toml" "$@"
}

case "$check" in
  codespell) run_codespell "$@" ;;
  ruff) run_ruff "$@" ;;
  *) python3 "$volley_repo/.ci/$check" "$@" ;;
esac
