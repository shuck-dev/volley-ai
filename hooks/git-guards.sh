#!/usr/bin/env bash
# Denies shell commands the swarm must not run, which hooks/README.md lists.

set -euo pipefail

input="$(cat)"
tool_name="$(jq -r '.tool_name // empty' <<<"$input")"

allow() { echo '{}'; exit 0; }
allow_explicit() {
  local reason="$1"
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "allow",
      permissionDecisionReason: $reason
    }
  }'

  exit 0
}
deny() {
  local reason="$1"
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'

  exit 0
}

[ "$tool_name" = "Bash" ] || allow

command="$(jq -r '.tool_input.command // empty' <<<"$input")"
hook_working_directory="$(jq -r '.cwd // empty' <<<"$input")"
[ -n "$command" ] || allow

# The repo git will run in: the -C target, else a leading cd target, else the hook cwd.
# That toplevel decides whether it is volley-ai, and with no resolvable directory the command text decides.
is_volley_ai() {
  local dir top
  dir="$(printf '%s' "$command" | sed -nE 's/.*git[[:space:]]+-C[[:space:]]+("([^"]+)"|'"'"'([^'"'"']+)'"'"'|[^[:space:]]+).*/\1/p' | head -n1)"

  if [ -n "$dir" ] && [[ "$dir" == \"*\" || "$dir" == \'*\' ]]; then dir="${dir:1:${#dir}-2}"; fi

  if [ -z "$dir" ]; then
    dir="$(printf '%s' "$command" | sed -nE 's/^[[:space:]]*cd[[:space:]]+("([^"]+)"|'"'"'([^'"'"']+)'"'"'|[^[:space:];&|]+)[[:space:]]*&&.*/\1/p' | head -n1)"

    if [ -n "$dir" ] && [[ "$dir" == \"*\" || "$dir" == \'*\' ]]; then dir="${dir:1:${#dir}-2}"; fi
  fi
  [ -n "$dir" ] || dir="$hook_working_directory"
  dir="${dir/#\~/$HOME}"

  if [ -n "$dir" ] && [[ "$dir" != /* ]] && [ -n "$hook_working_directory" ]; then dir="$hook_working_directory/$dir"; fi

  if [ -n "$dir" ] && top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" && [ -n "$top" ]; then
    [ "$top" = "/home/josh/gamedev/volley-ai" ] || [ "$(basename "$top")" = "volley-ai" ]

    return
  fi
  echo "$command" | grep -qE 'volley-ai'
}

# block-direct-push-to-main on the game repo only, not volley-ai.
if echo "$command" | grep -qE 'git[[:space:]]+(-C[[:space:]]+[^[:space:]]+[[:space:]]+)?push[[:space:]]+(-u[[:space:]]+)?[^[:space:]]*[[:space:]]+(main|master)([[:space:]]|$)'; then
  if ! is_volley_ai && ! echo "$command" | grep -qE -- '--force|--delete'; then
    deny "Direct push to main/master on the game repo is blocked. Push to a feature branch and land via PR."
  fi
fi

# never-rebase: git rebase is denied outright.
# --abort/--quit are the escape hatch out of a rebase in progress, so those are allowed.
if echo "$command" | grep -qE 'git[[:space:]]+rebase([[:space:]]|$)'; then
  if ! echo "$command" | grep -qE -- '--abort|--quit'; then
    deny "git rebase is blocked. Never rebase; merge main in instead (git merge main). If a rebase is genuinely needed, ask Josh."
  fi
fi

# branch-name guard: a Linear id (sh-N) leaks a private id onto a public surface.
# volley-ai pushes to main and has no branch convention, so exempt it.
if ! is_volley_ai; then
  newbranch="$(echo "$command" | grep -oE 'git[[:space:]]+(checkout[[:space:]]+-b|switch[[:space:]]+-c|branch|worktree[[:space:]]+add[[:space:]]+-b)[[:space:]]+[^[:space:]]+' | grep -oE '[^[:space:]]+$' || true)"

  if [ -n "$newbranch" ]; then
    if echo "$newbranch" | grep -qiE 'sh-[0-9]'; then
      deny "Branch name carries a Linear id (sh-N). The issue number on a branch is the GitHub number, no sh-/gh- prefix: feature/<number>-slug. Rename before creating."
    fi

    if echo "$newbranch" | grep -qE '^feature/' && ! echo "$newbranch" | grep -qE '^feature/[0-9]+(-[0-9]+)*-'; then
      deny "feature/ branch must be feature/<github-issue-number>-slug (e.g. feature/1075-drop-targets). Fix the name before creating."
    fi
  fi
fi

# pr-close guard: closing a challenge is Josh's call, not the swarm's.
if echo "$command" | grep -qE 'gh[[:space:]]+pr[[:space:]]+close([[:space:]]|$)'; then
  deny "gh pr close is blocked. Josh closes and merges challenges. If a PR should be superseded, tell Josh and let him close it."
fi

# no-verify guard: pre-commit hooks must run. --no-verify and -n are blocked.
# The scan stops at a semicolon, ampersand or pipe, so a later command's own -n (grep -n) is not the commit's.
if echo "$command" | grep -qE 'git[[:space:]]+commit[^;&|]*--no-verify' \
  || echo "$command" | grep -qE 'git[[:space:]]+commit[^;&|]*[[:space:]]-n([[:space:]]|$)'; then
  deny "git commit --no-verify is blocked. Pre-commit hooks (gdlint, gdformat, gut) must run. Fix the failures instead of bypassing them."
fi

# gh-comment guard: the swarm reports to the dispatcher and posts nothing on the PR.
# The API write paths are blocked as well as the porcelain.
if echo "$command" | grep -qE 'gh[[:space:]]+(pr|issue)[[:space:]]+comment([[:space:]]|$)' \
  || echo "$command" | grep -qE 'gh[[:space:]]+pr[[:space:]]+review([[:space:]]|$)'; then
  deny "Posting PR/issue comments is blocked. Comments and reviews are for humans; report findings to Josh in chat instead."
fi

if echo "$command" | grep -qE 'gh[[:space:]]+api([[:space:]]|$)' \
  && echo "$command" | grep -qE -- '-X[[:space:]]*(POST|PATCH)|-(-method|f|-field|F|-raw-field)([[:space:]]|=)' \
  && echo "$command" | grep -qE '/(comments|reviews|replies)([[:space:]/?"'\'']|$)'; then
  deny "Posting to a comments/reviews/replies endpoint via gh api is blocked. Comments and reviews are for humans; report findings to Josh in chat instead."
fi

# zz-scratch rm: Claude names every scratch file it will not commit with zz, and may delete those freely.
rm_token='(^|[[:space:]&|;`($\\/])rm[[:space:]]'

# One command segment is a plain rm of zz-named files: no recursion, every target's basename holds zz.
# Anything the parse cannot vouch for (quotes, variables, braces, unknown flags) is not a zz rm.
zz_rm_segment() {
  local seg="$1" word base targets=0 past_opts=false
  local -a words
  local LC_ALL=C
  [[ "$seg" =~ ^[A-Za-z0-9_./*?~=+,@:%[:space:]-]*$ ]] || return 1
  read -ra words <<<"$seg"
  [ "${words[0]:-}" = rm ] || return 1

  for word in "${words[@]:1}"; do
    if ! $past_opts; then
      case "$word" in
        --) past_opts=true; continue ;;
        --force|--verbose) continue ;;
        -*) [[ "$word" =~ ^-[fviI]+$ ]] || return 1; continue ;;
      esac
    fi
    base="${word##*/}"
    [[ "$base" == *zz* ]] || return 1
    targets=$((targets + 1))
  done
  [ "$targets" -gt 0 ]
}

# Exit 0: every segment is a zz rm. Exit 2: every rm is a zz rm but another command shares the line.
# Exit 1: no rm, or some rm is not a zz rm (the checks below decide).
zz_rm_check() {
  local seg found=false mixed=false

  while IFS= read -r seg; do
    [[ "$seg" =~ ^[[:space:]]*$ ]] && continue

    if [[ "$seg" =~ ^[[:space:]]*rm([[:space:]]|$) ]] \
      || printf '%s' "$seg" | sed -E "s/'[^']*'//g; s/\"[^\"]*\"//g" | grep -qE "$rm_token"; then
      zz_rm_segment "$seg" || return 1
      found=true
    else
      mixed=true
    fi
  done < <(printf '%s\n' "$command" | tr ';&|`()' '\n')
  $found || return 1
  $mixed && return 2

  return 0
}

zz_status=0
zz_rm_check || zz_status=$?
# Allow only when nothing but zz rm runs, so a mixed line gets no decision and the normal permission flow covers it.
[ "$zz_status" -eq 0 ] && allow_explicit "rm of zz-named scratch files only (no recursion): allowed without a prompt."
[ "$zz_status" -eq 2 ] && allow

# rm-permission-reason: quoted strings are data, so the token check drops them first.
unquoted_command="$(printf '%s' "$command" | sed -E "s/'[^']*'//g; s/\"[^\"]*\"//g")"
if echo "$unquoted_command" | grep -qE '(^|[[:space:]&|;`($\\/])rm[[:space:]]'; then
  # Chained/piped: a separator, subshell, or newline alongside the rm.
  if [[ "$command" == *$'\n'* ]] || echo "$command" | grep -qE '(&&|\|\||;|\||`|\$\()'; then
    deny "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step."
  fi

  # Standalone rm -rf: recursive AND force, any spelling.
  recursive=false
  force=false
  # A flag starts its own word, so a dash inside a filename (volley-pr-skill) is not one.
  echo "$command" | grep -qE -- '(^|[[:space:]])(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)([[:space:]]|$)' && recursive=true
  echo "$command" | grep -qE -- '(^|[[:space:]])(-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]]|$)' && force=true
  if $recursive && $force; then
    deny "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh."
  fi
  # Standalone plain rm: allowed (still surfaces in the "ask" permission list).
fi

allow
