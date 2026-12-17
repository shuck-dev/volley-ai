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
ask() {
  local reason="$1"
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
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

volley_ai_toplevel=/home/josh/gamedev/volley-ai
push_to_main_pattern='git[[:space:]]+([^;&|]*[[:space:]])?push([[:space:]]|$)|xargs[[:space:]]+([^;&|]*[[:space:]])?git[[:space:]]+([^;&|]*[[:space:]])?push'
branch_create_pattern='git[[:space:]]+([^;&|]*[[:space:]])?(checkout[[:space:]]+-b|switch[[:space:]]+-c|branch|worktree[[:space:]]+add[[:space:]]+-b)[[:space:]]+[^[:space:]]+'

# A command starting with one of these is run by something the walk cannot follow.
untracked_first_words=' { } if then else elif fi while until do done for case esac ! time command builtin exec eval sh bash zsh dash env xargs popd sudo nohup coproc select function export source . alias declare typeset readonly local '

# A git that takes its repository from somewhere other than its directory or its one -C.
redirected_git_pattern='GIT_DIR=|GIT_WORK_TREE=|(^|[[:space:]])env([[:space:]]|$)|xargs|[[:space:]]-c|--git-dir|--work-tree'

# The first token of a command word list, quotes removed.
# A leading option (cd -P, pushd -n) is skipped.
first_path_word() {
  local token
  token="$(printf '%s' "$1" | sed -nE 's/^[[:space:]]*(-[-[:alnum:]]+[[:space:]]+)*("([^"]*)"|'"'"'([^'"'"']*)'"'"'|[^[:space:];&|()]+).*/\2/p')"

  if [[ "$token" == \"*\" || "$token" == \'*\' ]]; then token="${token:1:${#token}-2}"; fi
  printf '%s' "$token"
}

# A directory word against the directory it is read from: ~ expands, a relative path joins the base.
# With no base to join, a relative path resolves to nothing, which stands for an unknown directory.
resolve_dir() {
  local base="$1" target="$2"

  # shellcheck disable=SC2088
  if [[ "$target" == "~" || "$target" == "~/"* ]]; then target="$HOME${target:1}"; fi

  if [[ "$target" != /* ]]; then
    if [ -z "$base" ]; then target=""; else target="$base/$target"; fi
  fi
  printf '%s' "$target"
}

# git runs in a directory: only a toplevel that is exactly volley-ai counts.
# An unknown directory is outside, and so is a clone that merely carries the name.
dir_is_volley_ai() {
  local top
  [ -n "$1" ] || return 1
  top="$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" || return 1

  [ "$top" = "$volley_ai_toplevel" ]
}

# Between git and push only a single leading -C <dir> is followed.
# Any other option may point git elsewhere.
git_options_are_followable() {
  local between
  between="$(printf '%s' "$1" | sed -nE 's/^.*git[[:space:]]+(([^[:space:]]+[[:space:]]+)*)push([[:space:]].*)?$/\1/p')"

  [[ "$between" =~ ^[[:space:]]*$ || "$between" =~ ^-C[[:space:]]+[^[:space:]]+[[:space:]]*$ ]]
}

# True when a command's text holds something the walk cannot resolve: an expansion or a heredoc.
has_unresolvable_text() {
  [[ "$1" == *'$'* || "$1" == *'`'* || "$1" == *'<<'* ]]
}

# Moves the walk for one cd or pushd, which only counts when it surely ran in this shell and surely succeeded.
walk_change_directory() {
  local text="$1" target moved

  if [ "$walk_previous_terminator" = '|' ] || [ "$walk_terminator" = '|' ] \
    || { [ "$walk_terminator" = '&' ] && [ "$walk_terminator_next" != '&' ]; } \
    || has_unresolvable_text "$text"; then
    walk_untracked=1

    return
  fi
  target="$(first_path_word "${text#*"$walk_cd_word"}")"
  [ -n "$target" ] || target="$HOME"
  moved="$(resolve_dir "$walk_dir" "$target")"

  # A directory that does not exist means the cd failed, and the next command ran where it was.
  if [ -n "$moved" ] && [ -d "$moved" ]; then walk_dir="$moved"; else walk_dir=""; fi
}

# Judges one simple command.
# A cd or pushd moves the directory the rest of the command runs in.
# A command matching walk_pattern is counted by the repo its own git targets (-C, else that directory).
walk_consume() {
  local text="$seg" first_word dir target
  seg=""
  read -r first_word _ <<<"$text" || true

  if [[ "$untracked_first_words" == *" $first_word "* ]] || [[ "$first_word" == *=* ]] || [[ "$text" == *'<<'* ]]; then
    walk_untracked=1
  fi

  if [[ "$text" =~ ^[[:space:]]*(cd|pushd)([[:space:]]|$) ]]; then
    walk_cd_word="${BASH_REMATCH[1]}"
    walk_change_directory "$text"
    walk_previous_terminator="$walk_terminator"

    return
  fi
  walk_previous_terminator="$walk_terminator"
  [[ "$text" =~ $walk_pattern ]] || return 0

  walk_matched=$((walk_matched + 1))
  dir="$walk_dir"
  target="$(printf '%s' "$text" | sed -nE 's/.*git[[:space:]]+-C[[:space:]]+(.*)/\1/p')"

  if [ -n "$target" ]; then
    target="$(first_path_word "$target")"

    if has_unresolvable_text "$target"; then dir=""; else dir="$(resolve_dir "$walk_dir" "$target")"; fi
  fi

  if [ "$walk_untracked" -ne 0 ] || [[ "$text" =~ $redirected_git_pattern ]] || ! git_options_are_followable "$text" \
    || [ "$(printf '%s' "$text" | grep -oE '[[:space:]]-C[[:space:]]' | wc -l)" -gt 1 ] \
    || ! dir_is_volley_ai "$dir"; then
    walk_outside=$((walk_outside + 1))
  fi
}

# Reads the command one simple command at a time, in order, so each git is judged where it runs.
# Quotes and backslashes keep their text in one command, and ( ) scope a cd to its subshell.
# A construct it cannot follow marks the rest untracked, and every git after it counts as outside.
# Counts the commands matching $1 in walk_matched, and those running outside volley-ai in walk_outside.
# plugins/git-guards.js walkCommands is the twin: change them together.
walk_commands() {
  walk_pattern="$1"
  walk_dir="$hook_working_directory"
  walk_matched=0
  walk_outside=0
  walk_untracked=0
  walk_terminator=""
  walk_terminator_next=""
  walk_previous_terminator=""
  seg=""

  local quote="" char position
  local -a saved_dirs=()

  for ((position = 0; position < ${#command}; position++)); do
    char="${command:position:1}"

    if [ -n "$quote" ]; then
      seg+="$char"
      [ "$char" != "$quote" ] || quote=""
      continue
    fi
    walk_terminator="$char"
    walk_terminator_next="${command:position+1:1}"

    case "$char" in
      "'" | '"') quote="$char"; seg+="$char" ;;
      \\) seg+="$char${command:position+1:1}"; position=$((position + 1)) ;;
      ';' | '&' | '|' | $'\n') walk_consume ;;
      '(')
        # name() defines a function whose body runs later, somewhere the walk does not look.
        if [[ "$seg" =~ ^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*[[:space:]]*$ && "${command:position+1:1}" == ')' ]]; then walk_untracked=1; fi
        walk_consume
        saved_dirs+=("$walk_dir")
        ;;
      ')')
        walk_consume

        if [ "${#saved_dirs[@]}" -gt 0 ]; then
          walk_dir="${saved_dirs[-1]}"
          unset 'saved_dirs[-1]'
        fi
        ;;
      *) seg+="$char" ;;
    esac
  done

  # A quote left open swallowed the rest of the command, so what ran after it is unknown.
  [ -z "$quote" ] || walk_untracked=1
  walk_terminator=""
  walk_terminator_next=""
  walk_consume
}

# Every git of the branch-creating kind runs in volley-ai, and the walk found one (a creation it cannot find is not vouched for).
is_volley_ai() {
  walk_commands "$branch_create_pattern"
  [ "$walk_outside" -eq 0 ] && [ "$walk_matched" -gt 0 ]
}

# command-rules.py parses the command the way a shell would and judges what runs, so a quoted string, a comment, a message or a pattern is data.
# It prints JSON: push_main, rebase, branch_names, block (a reason or null) and delete (a decision and its reason).
# A script that fails answers nothing, and the command is allowed.
# plugins/git-guards.js calls the same script: the rules live there once.
rules="$(printf '%s' "$command" | python3 "$(dirname "${BASH_SOURCE[0]}")/command-rules.py" 2>/dev/null)" || allow
# An answer that is not the expected JSON is no answer either.
jq -e 'has("push_main") and has("rebase") and has("branch_names") and (.delete | has("decision"))' <<<"$rules" >/dev/null 2>&1 || allow
rule() { jq -r "$1" <<<"$rules"; }

# block-direct-push-to-main on the game repo only, not volley-ai.
# Each push is judged by the repo its own git runs in, which the walk reads.
# A push that may reach main (--all, --mirror, a glob or a variable refspec) asks instead of denying, after the denies below have had their say.
push_ask=""

if [ "$(rule .push_main)" = true ] || [ "$(rule '.push_unsure // false')" = true ]; then
  walk_commands "$push_to_main_pattern"

  # A push the walk did not find (an unbalanced quote) is not vouched for.
  if [ "$walk_outside" -gt 0 ] || [ "$walk_matched" -eq 0 ]; then
    if [ "$(rule .push_main)" = true ]; then
      deny "Direct push to main/master on the game repo is blocked. Push to a feature branch and land via PR."
    fi

    push_ask="This push may reach main/master on the game repo (--all, --mirror, a glob or a variable refspec): confirm the branch it pushes."
  fi
fi

# never-rebase: git rebase is denied outright.
# --abort/--quit are the escape hatch out of a rebase in progress, so command-rules.py leaves those out.
if [ "$(rule .rebase)" = true ]; then
  deny "git rebase is blocked. Never rebase; merge main in instead (git merge main). If a rebase is genuinely needed, ask Josh."
fi

# branch-name guard: a Linear id (sh-N) leaks a private id onto a public surface.
# volley-ai pushes to main and has no branch convention, so exempt it.
if [ "$(rule '.branch_names | length')" -gt 0 ] && ! is_volley_ai; then
  while IFS= read -r newbranch; do
    if [[ "${newbranch,,}" =~ sh-[0-9] ]]; then
      deny "Branch name carries a Linear id (sh-N). The issue number on a branch is the GitHub number, no sh-/gh- prefix: feature/<number>-slug. Rename before creating."
    fi

    if [[ "$newbranch" == feature/* ]] && ! [[ "$newbranch" =~ ^feature/[0-9]+(-[0-9]+)*- ]]; then
      deny "feature/ branch must be feature/<github-issue-number>-slug (e.g. feature/1075-drop-targets). Fix the name before creating."
    fi
  done < <(rule '.branch_names[]')
fi

# gh pr close, PR and issue comments and reviews, comment endpoints of gh api, and git commit --no-verify or -n.
block_reason="$(rule '.block // empty')"
[ -z "$block_reason" ] || deny "$block_reason"

# The delete rules: rm, the other deleters, and a command word that cannot be known before it runs.
# Allow is the zz scratch rm alone.
# A mixed line asks, so the prompt comes from this hook and no settings ask rule is needed.
# The denies are a chained rm and rm -rf. Everything else that deletes only asks.
delete_decision="$(rule .delete.decision)"
delete_reason="$(rule .delete.reason)"

[ "$delete_decision" != deny ] || deny "$delete_reason"
[ -z "$push_ask" ] || ask "$push_ask"

case "$delete_decision" in
  allow) allow_explicit "$delete_reason" ;;
  ask) ask "$delete_reason" ;;
esac

allow
