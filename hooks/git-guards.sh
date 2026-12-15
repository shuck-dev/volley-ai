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
push_to_main_pattern='git[[:space:]]+([^;&|]*[[:space:]])?push[[:space:]]+(-u[[:space:]]+)?[^[:space:]]*[[:space:]]+(main|master)([[:space:]]|$|[;&|<>)"'"'"'])|xargs[[:space:]]+([^;&|]*[[:space:]])?git[[:space:]]+([^;&|]*[[:space:]])?push'
branch_create_pattern='git[[:space:]]+(checkout[[:space:]]+-b|switch[[:space:]]+-c|branch|worktree[[:space:]]+add[[:space:]]+-b)[[:space:]]+[^[:space:]]+'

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

# Every git of the branch-creating kind runs in volley-ai (vacuously, when there is none).
is_volley_ai() {
  walk_commands "$branch_create_pattern"
  [ "$walk_outside" -eq 0 ]
}

# block-direct-push-to-main on the game repo only, not volley-ai.
if echo "$command" | grep -qE "$push_to_main_pattern"; then
  walk_commands "$push_to_main_pattern"

  # A gate match the walk found no push for (an unbalanced quote) is not vouched for.
  if { [ "$walk_outside" -gt 0 ] || [ "$walk_matched" -eq 0 ]; } && ! echo "$command" | grep -qE -- '--force|--delete'; then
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
rm_token='(^|[[:space:]&|;`($\\/])rm([[:space:]]|$)'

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
# Allow only when nothing but zz rm runs.
# A mixed line asks, so the prompt comes from this hook and no settings ask rule is needed.
[ "$zz_status" -eq 0 ] && allow_explicit "rm of zz-named scratch files only (no recursion): allowed without a prompt."
[ "$zz_status" -eq 2 ] && ask "rm of zz-named scratch files shares the line with another command: confirm the whole line."

# rm-permission-reason: an unquoted rm token decides the chained-rm deny, since quoted strings are data there.
# Whether any deleting command is named at all is read from the raw text, so a quote or backslash cannot hide it.
# A deleter is a word: rm, rmdir, unlink, shred or find's -delete, so rmdir and a commit message that says rm ask too.
deleter_word_pattern='(^|[^[:alnum:]_])(rm|rmdir|unlink|shred)([^[:alnum:]_]|$)|(^|[^[:alnum:]_-])-delete([^[:alnum:]_-]|$)'
unquoted_command="$(printf '%s' "$command" | sed -E "s/'[^']*'//g; s/\"[^\"]*\"//g")"
quote_free_command="$(printf '%s' "$command" | tr -d "'\"\\\\")"

if echo "$command" | grep -qE "$deleter_word_pattern" || echo "$quote_free_command" | grep -qE "$deleter_word_pattern"; then
  # Chained/piped: a separator, subshell, or newline alongside an unquoted rm.
  if echo "$unquoted_command" | grep -qE "$rm_token" \
    && { [[ "$command" == *$'\n'* ]] || echo "$command" | grep -qE '(&&|\|\||;|\||`|\$\()'; }; then
    deny "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step."
  fi

  # Recursive AND force, any spelling, read with the quotes removed so a quoted rm or a -c string counts.
  recursive=false
  force=false
  # A flag starts its own word, so a dash inside a filename (volley-pr-skill) is not one.
  echo "$quote_free_command" | grep -qE -- '(^|[[:space:]])(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)([[:space:]]|$)' && recursive=true
  echo "$quote_free_command" | grep -qE -- '(^|[[:space:]])(-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]]|$)' && force=true

  if $recursive && $force; then
    deny "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh."
  fi

  # Any other deleter, with the denies above not firing, is not a zz scratch rm: Josh confirms it.
  ask "A deleting command (rm, rmdir, unlink, shred, find -delete) that is not a plain zz-named scratch rm: confirm what it deletes."
fi

# Other deleters only ask, never deny: git clean, rsync that removes files, a move into /dev/null, and inline code that deletes.
# Inline code lives inside quotes, so it is read from the raw text.
# The other three read command_words: quoted strings removed, except a quoted single bare word (git "clean", "rsync"), which keeps its text.
# A commit message or a grep pattern is quoted data, so it never counts as a command.
# plugins/git-guards.js otherDeleterNamed is the twin: change them together.
inline_delete_pattern='(^|[^[:alnum:]_])(os\.(remove|unlink|rmdir|removedirs)|shutil\.rmtree)([^[:alnum:]_]|$)|\.(rm|rmdir|unlink)(Sync)?[[:space:]]*\(|(^|[^[:alnum:]_.])(rm|rmdir|unlink)Sync[[:space:]]*\('
rsync_word_pattern='(^|[^[:alnum:]_])rsync([^[:alnum:]_]|$)'
rsync_delete_pattern='(^|[[:space:]])--(del|delete[a-z-]*|remove-(source|sent)-files)([=[:space:]]|$)'
move_to_null_pattern='(^|[^[:alnum:]_])mv[[:space:]]+([^;&|]*[[:space:]])?/dev/null([^[:alnum:]_/.-]|$)'
# bash, sh, zsh or dash with -c (also clustered, as in -lc) runs a string, and so does eval.
# So does a pipe into a shell (optionally behind sudo), and a here-string or heredoc fed to one.
nested_shell_pattern='(^|[^[:alnum:]_])(bash|sh|zsh|dash)[[:space:]]+([^;&|]*[[:space:]])?-[a-zA-Z]*c[a-zA-Z]*([[:space:]]|$)|(^|[^[:alnum:]_])eval([^[:alnum:]_]|$)|(^|[^|])\|[[:space:]]*(sudo[[:space:]]+([^;&|]*[[:space:]])?)?([^[:space:];&|]*/)?(bash|sh|zsh|dash)([^[:alnum:]_./-]|$)|(^|[^[:alnum:]_])(bash|sh|zsh|dash)([[:space:]][^;&|<]*)?<<'
# Between git and clean only git's own options may stand: -C dir, -c key=value, or a --flag.
git_clean_pattern='(^|[^[:alnum:]_])git[[:space:]]+(((-C|-c)[[:space:]]+[^[:space:]]+|--?[A-Za-z][A-Za-z-]*(=[^[:space:]]+)?)[[:space:]]+)*clean([[:space:]]|$)'
command_words="$(printf '%s' "$command" | sed -E "s/\"([A-Za-z0-9_.\/=-]+)\"/\1/g; s/'([A-Za-z0-9_.\/=-]+)'/\1/g; s/'[^']*'//g; s/\"[^\"]*\"//g" | tr -d "\\\\")"

# True when git clean's arguments hold a dry-run flag.
# The word after -e or --exclude is a pattern, and the rest of a cluster after e is too, so a -n there is not a flag.
args_have_dry_run() {
  local word letter index skip=false
  local -a words
  read -ra words <<<"$1"

  for word in "${words[@]}"; do
    if $skip; then skip=false; continue; fi

    case "$word" in
      --dry-run) return 0 ;;
      --exclude) skip=true ;;
      --*) ;;
      -*)
        for ((index = 1; index < ${#word}; index++)); do
          letter="${word:index:1}"
          [ "$letter" != n ] || return 0

          if [ "$letter" = e ]; then
            [ $((index + 1)) -lt ${#word} ] || skip=true
            break
          fi
        done
        ;;
    esac
  done

  return 1
}

# True when some git clean runs for real: a segment of the command holds git clean and no dry-run flag.
git_clean_runs_for_real() {
  local seg rest

  while IFS= read -r seg; do
    [[ "$seg" =~ $git_clean_pattern ]] || continue
    rest="${seg#*"${BASH_REMATCH[0]}"}"
    args_have_dry_run "$rest" || return 0
  done < <(printf '%s\n' "$command_words" | tr ';&|`()' '\n')

  return 1
}

other_deleter_named() {
  local text

  for text in "$command" "$quote_free_command"; do
    echo "$text" | grep -qE "$inline_delete_pattern" && return 0
  done
  echo "$command_words" | grep -qE "$move_to_null_pattern" && return 0
  # A nested shell string is code the checks above cannot read, whatever quotes hold it, so it asks.
  echo "$command_words" | grep -qE "$nested_shell_pattern" && return 0

  if echo "$command_words" | grep -qE "$rsync_word_pattern" && echo "$command_words" | grep -qE -- "$rsync_delete_pattern"; then return 0; fi
  git_clean_runs_for_real
}

if other_deleter_named; then
  ask "git clean, rsync that removes files, a move into /dev/null, or inline code that deletes: confirm what it deletes."
fi

allow
