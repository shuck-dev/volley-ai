# Claude Code hooks

Enforcement hooks ported from the OpenCode `volley-ai/plugins/*.js` set BACK to
Claude Code hooks (shell scripts + jq, matching the shape of the original
Claude hooks these plugins were themselves ported FROM: em-dash-pre-tool.sh,
block-pr-merge, git-rebase-ask, rm-permission-reason, linear-issue-body-cap,
linear-comment-body-cap, synthesis-body-cap, reviewer-inline-comment-cap,
injection_guard.sh, pr-mention-state-check.sh).

This port is informed by the OpenCode JS, which is battle-tested and includes
fixes/refinements beyond the original shell hooks, not re-derived from
scratch.

Each script reads the Claude Code hook JSON on stdin (`.tool_name`,
`.tool_input`, `.tool_response`, `.transcript_path`, etc.) and writes a
decision JSON to stdout. Fail open throughout: unparsable input, or a tool
the guard does not recognise, always allows.

## Files

- **git-guards.sh** (`PreToolUse` / `Bash`) — direct push to main/master on the
  game repo (not `volley-ai`, not `--force`/`--delete`; each push is judged by the
  repo its own git runs in, following `cd`, `pushd`, subshells and `-C` in order; it fails closed, so an
  unresolved directory or a construct it cannot follow counts as outside); `rm` chained with
  other commands via a separator/subshell/newline; standalone `rm -rf`
  (recursive AND force, any spelling). An `rm` is non-recursive with every
  target's basename holding `zz` (the name for scratch files Claude will not
  commit) qualifies: a line made only of such rm segments is allowed with no
  prompt. Any other rm the hook sees gets `permissionDecision: "ask"` with a
  short reason: a non-zz rm, a zz rm mixed with a non-zz target, or zz rm
  segments sharing the line with another command (the chained-rm deny does not
  fire for that last case). The denies keep precedence: chained rm and `rm -rf`
  deny, never ask. The hook fails closed on any deleting command it cannot vouch for: a line
  whose raw text, quotes and backslashes included, names `rm`, `rmdir`, `unlink`,
  `shred` or find's `-delete` as a word asks (`"rm" foo`, `bash -c "rm foo"`,
  `rm${IFS}foo`, `xargs rm`, `r''m foo`). A quoted rm or `-c` string that also
  holds a recursive and a force flag denies like `rm -rf`. A commit message
  that mentions rm therefore prompts too, and one that says `rm -rf` is denied.
  These other deleters ask and never deny, and never pass silently: `git clean`
  with any flags (a segment holding a dry-run `-n` or `--dry-run` stays without
  a decision; the word after `-e` or `--exclude` is a pattern, so
  `git clean -f -e -n` still asks), `rsync` with `--remove-source-files` or
  `--del`/`--delete*`, `mv <anything> /dev/null`, and inline code that deletes
  (`os.remove`, `os.unlink`, `os.rmdir`, `shutil.rmtree`, any `.rm(`, `.rmdir(`
  or `.unlink(` call with or without `Sync`, and a bare `rmSync(`,
  `rmdirSync(` or `unlinkSync(`) anywhere in the text, so `require('fs')` and
  a destructured import are caught. `git clean`, `rsync` and `mv` read the
  command with quoted content removed, so a commit message or a grep pattern
  that names them is data and gets no decision. The one exception is a quoted
  string that is a single bare word (`git "clean" -fd`, `"rsync" -a --delete`),
  which keeps its text because a quoted command word still runs. `git clean`
  also needs only git's own options (`-C dir`, `-c key=value`, `--flag`)
  before it, so `git commit -m clean` is not one.
  A nested shell string asks whatever it holds: `bash`, `sh`, `zsh` or `dash`
  with `-c` (clustered flags such as `-lc` count) and `eval`, read from the
  command with quoted content removed, so `echo "bash -c"` and `bash script.sh`
  stay silent. A deny inside still wins (`bash -c 'rm -rf x'` denies).
  A script fed to a shell asks the same way: a pipe into `bash`, `sh`, `zsh` or
  `dash` (with flags, behind `sudo`, or by path: `| bash -s`, `| sudo bash`), a
  here-string (`bash <<< "..."`) and a heredoc (`bash <<EOF`). The text is read
  with quoted content removed, so `echo "x | bash"` stays silent, and so do
  `bash script.sh`, `bash ./.ci/run_gut.sh`, `source x` and a fallback after
  `||`. A plain `bash < file` redirect is not covered.
  Not covered: a deleter reached through an import alias or a script file.
  Every rm in the line must qualify to be allowed, and a quote, variable, brace
  or unknown flag in an rm falls back to the checks above. The hook raises the
  prompt itself, so the user settings need no `Bash(rm:*)` ask rule (and an ask
  rule there would override the hook's zz allow, so it must not exist). `git commit` with `--no-verify` or `-n`,
  read only up to the next `;`, `&` or `|` so a later `grep -n` does not count.
  Also denied: `git rebase` (`--abort`/`--quit` pass), a new branch with a Linear
  id or a malformed `feature/` name, `gh pr close`, and posting PR or issue
  comments and reviews.
  Denies and asks via `hookSpecificOutput.permissionDecision` (`"deny"`, `"ask"`). Tests:
  `hooks/tests/git-guards.test.sh`.

  Known gaps: the push guard's outer gate matches `git push [-u] <remote> main|master` only.
  A refspec (`HEAD:main`, `main:main`, `+main`, `refs/heads/main`), a flag before the remote (`--set-upstream`, `-o`, `-q`), a bare `git push` all pass the gate, and so does any command with `--force` or `--delete` anywhere in it (`git push --force origin main`, `git push origin main --delete`).
  GitHub's rules on volley main (`pull_request`, `non_fast_forward`, `deletion`) reject direct pushes, force pushes and deletes for everyone, so those pushes fail on the server, and the hook is defence in depth.
- **pr-skill-gate.sh** (`PostToolUse` / `Skill`, `PreToolUse` / `Bash`): loading
  the `pr` skill stamps the time, and `gh pr create`, or `gh pr edit` setting a
  title or body, is denied unless that stamp is under 15 minutes old. Label,
  reviewer and ready-state edits pass. Registered in the volley repo's
  `.claude/settings.json`. Tests: `hooks/tests/pr-skill-gate.test.sh`.
- **code-style-skill-gate.sh** (`PostToolUse` / `Skill`, `Read`,
  `PreToolUse` / `Edit|Write`): loading the `code-style` skill, or a Read of
  its `SKILL.md`, stamps the time, and an Edit or Write of a `.gd` or `.tscn`
  file is denied unless that stamp is under an hour old. The Read stamps
  because a subagent has no Skill tool and reads skills by path. Each stamp is
  keyed on `session_id` and `agent_id`, so every subagent loads the skill
  itself. Hooks fire on subagent tool calls: the usage log records them with
  `agent_id`, and the `pr-skill-gate` stopped two subagents on 2026-12-06. A
  `.gd` written through Bash passes ungated. Registered in the volley repo's
  `.claude/settings.json`. OpenCode mirror: `plugins/code-style-skill-gate.js`.
  Tests: `hooks/tests/code-style-skill-gate.test.sh`.
- **issue-rule-gate.sh** (`PostToolUse` / `Read`, `PreToolUse` / `mcp__linear__save_issue`): a Read of
  `trunk_dev_cycle/feedback_when_work_earns_an_issue.md` stamps the time, and a Linear issue create (no `id` in
  the input; an `id` makes an update, which passes) is denied unless that stamp is under an hour old. The deny
  names the file and its one-line rule, and it fires when the file is absent too. Each stamp is keyed on
  `session_id` and `agent_id`. Registered in the volley repo's `.claude/settings.json`. Tests:
  `hooks/tests/issue-rule-gate.test.sh`.
- **reminder-window.sh**: the shared window for reminder hooks, sourced by `code-style-skill-gate.sh` and
  `issue-rule-gate.sh`. One hour is the default for reminder hooks. Josh, 2026-12-17: "for reminder hooks 1h is
  default". `pr-skill-gate.sh` and `memory-scan-gate.sh` keep their own 15 minutes: they gate a write, not a reminder.
- **battle-check.sh** (`Stop`): blocks the stop once per PR when this session
  opened it (any title type) and dispatched no reviewer agent naming its number
  afterwards. A create piped through `| tail` leaves no URL, so the number falls
  back to the open PR for the create's `--head`/`-H` (`gh pr list --head`, `-R` honoured); with no `--head` it names no number, since the payload cwd is the session's, not where the command ran. A sweep gets its one
  path-matched reviewer like any off-stream PR. It sees a reviewer go out, not the battle
  finish, and not a PR a minion opened. Registered in the volley repo's
  `.claude/settings.json`. Tests: `hooks/tests/battle-check.test.sh`.
- **battle-reminder.sh** (`PostToolUse` / `Bash`): after a successful
  `gh pr create`, whatever the title type, injects `additionalContext` telling
  the dispatcher to load the battle skill and battle the PR before the turn
  ends. The PR number comes from a pull URL in the tool response, else
  the open PR for the create's `--head`/`-H` (never the cwd's branch), else the text says "the PR just opened".
  Never blocks; fails open. OpenCode mirror: `plugins/battle-reminder.js`.
  Tests: `hooks/tests/battle-reminder.test.sh`.
- **approve-cleanup.sh** (`PostToolUse` / `Bash`): after a successful
  `gh workflow run bot-review.yml` with `event=APPROVE` and `pr=<n>`, runs
  `scripts/pr/remove-pr-worktree.sh <n>`: restores `.import` churn, removes the
  PR head branch's clean worktree (double `--force`, the harness locks them) and
  deletes the `worktree-agent-*` branches at its commit. A dirty worktree, the
  main tree and a branch with no worktree are left alone. The `-f body=` value is
  blanked before matching. Reports one line per action as `additionalContext`;
  never blocks. OpenCode mirror: `plugins/approve-cleanup.js`. Tests:
  `hooks/tests/approve-cleanup.test.sh`.
- **limit-cause-reminder.sh** (`PostToolUseFailure` / `Bash`): when a failed command's output shows a tripped
  limit or a failed check, injects `additionalContext` that names
  `trunk_dev_cycle/feedback_a_tripped_limit_names_its_cause.md` and asks for the cause, and for whether a greater
  problem sits under it, before the minimal fix. It reads only the failure event's `error`, because a nonzero exit
  reaches `PostToolUseFailure` and never `PostToolUse`. It matches a gdlint `(max-returns)`, `(max-file-lines)`,
  `(max-public-methods)`, `(function-arguments-number)` or `(max-line-length)`, a whole `watch-ci.sh` line ending
  `=failure`, `=timed_out`, `=cancelled`, `=action_required`, `=startup_failure` or `=stale` (every conclusion it exits nonzero on), and a lefthook failed step (`🥊 name` at the start of a line, since the banner of every
  run also carries the glyph). A failing command matching none stays quiet. The cap hooks' "is N chars; the cap is"
  is not matched: those caps deny in `PreToolUse`, so they never reach Bash output. Never blocks. Registered in the
  volley repo's `.claude/settings.json`. Tests: `hooks/tests/limit-cause-reminder.test.sh`.
- **em-dash.sh** (`PreToolUse` / `Bash`, `Edit`, `Write`,
  `mcp__linear__save_*`) bans U+2014 and the spaced-hyphen prose connector
  (`word - word`) on every prose-writing surface. Bash is scanned only when the
  command writes prose to a permanent surface (commit, `gh pr create/edit`,
  redirect/heredoc into a text file), since a bash command otherwise
  legitimately contains a dash as a search pattern. Even then, a lone dash that
  is shell syntax (a stdin argument after a flag, or one feeding a heredoc,
  redirect or pipe) is ignored. A heredoc body fed to an interpreter
  (`python3 - <<EOF`, `node`, `awk`) or redirected into a code file is code:
  only the em-dash check reads it, and a commit or PR later in the same
  command is still scanned. A shell heredoc (`bash <<EOF`) stays prose, since
  it can hold a commit. A bullet inside a blockquote is a list marker and
  passes; prose hyphens in the same line still count. In Edit and Write, inline code spans and fenced
  blocks are code, so only the em-dash check reads them. Edit scans only
  `new_string`, never `old_string` (matching a dash to remove it is the cure,
  not the violation). Tests: `hooks/tests/em-dash.test.sh`, run by pre-commit
  when anything under `hooks/` changes.
- **caps.sh** (`PreToolUse` / `mcp__linear__save_issue`,
  `mcp__linear__save_comment`, `Bash`) — the four output-length caps: Linear
  issue body (600), Linear comment body (300), synthesis verdict body via
  `gh ... bot-review.yml -f body=` (300), reviewer inline comment via
  `gh api pulls/.../{reviews,comments}` POST body (300). Claude's MCP tool
  names are already fully qualified, so this uses exact tool-name matches
  rather than the loose `/linear/i` regex the OpenCode plugin needed. It also
  runs on `PostToolUse` / `mcp__linear__save_issue`: after a body edit
  (`description` or `patch`), it measures the saved description in the response
  and blocks with a cut-it-back instruction when it exceeds 600, since a patch
  carries no full body to pre-check. Tests: `hooks/tests/caps.test.sh`.
- **runner-pipe-guard.sh** (`PreToolUse` / `Bash`, logic in `runner-pipe-guard.py`): denies a project
  runner whose output is piped into another command: `watch-ci.sh`, `watch-merge.sh`, any `.ci/**.sh` or
  `.ci/**.py` check (so `run_gut.sh` and `gut.sh`) and `lefthook run`. A pipe swaps the runner's exit code for
  the last command's and lets `tail` cut the failed-check list, which read as a green CI on 2026-12-13. The
  scanner splits the line like a shell (quotes, `$(...)`, backticks, `( )` and `{ }` groups, heredoc bodies,
  comments), skips env assignments and wrappers (`bash`, `timeout`, `env`, `nohup`, `bash -c '...'`), and
  looks only at the command word, so `grep watch-ci.sh | head` and `$(git rev-parse HEAD | head)` as an
  argument pass. It passes a runner unpiped, redirected to a file (`> f 2>&1`), followed by `; echo exit=$?`,
  or with stdout redirected before the pipe. The `|&` operator is denied even then. Fails open on unparsable
  input. Tests: `hooks/tests/runner-pipe-guard.test.sh`.
- **sleep-guard.sh** (`PreToolUse` / `Bash`, logic in `sleep-guard.py`): denies a Bash command that runs
  `sleep`: bare, after `;`, `&&`, `||`, `|` or a newline, inside `$(...)`, backticks, a loop body or
  `bash -c '...'`, and through `timeout`, `nohup`, `env` or an absolute path. Waiting on GitHub with a sleep
  guesses at the delay; the deny names `scripts/pr/watch-ci.sh <pr> <sha>`, `scripts/pr/watch-merge.sh` and
  `gh event listen`, run in the background. It loads runner-pipe-guard.py's scanner, so both guards split a
  line the same way, and it reads only the command word: `grep sleep f`, `scratchpads/sleep/`, `sleeper`,
  `--sleep 5` and a commit message mentioning sleep pass. It gates the Bash tool call only, so a script that
  sleeps inside (`watch-ci.sh`) is unaffected. Fails open when python3 is missing or the input is
  unparsable. Tests: `hooks/tests/sleep-guard.test.sh`.
  It does not catch, by design: `sleep` reached through `xargs`, `eval`, an unknown wrapper such as `setsid`,
  a script piped or here-stringed into a shell, or an interpreter (`python3 -c`). The guard targets the habitual
  `sleep N`.
- **cycle-capacity.sh** (`PreToolUse` / `mcp__linear__save_issue`): denies a save that sets `cycle` to a
  future cycle already at or over capacity, and names the first later cycle with room, or the Vault when
  none has. It also denies the inverse: a save into a later future cycle while an earlier upcoming cycle
  (after the current one, before the target) is under capacity, naming the earliest such cycle. Under
  capacity means the count is below capacity, so 18 issues against 18.7 leaves room for one. A spike,
  labelled `spike` on the issue or in `labels` or `addLabels`, skips the earlier-cycle check: its
  one-cycle lookahead stays judgement, not enforced.
  Every deny ends with a running total of each upcoming cycle, current through last, one line each
  ("Cycle 20: 17 of 18.7, room for 2"; room for N counts the issues that still fit under capacity). The same
  script also runs on `PostToolUse` / `mcp__linear__save_issue` and reports those totals as
  `additionalContext` after any save that sets a cycle, counting the issue just saved, so the live counts
  reach the model on an allowed save too. After the totals it adds a graduation reminder: one line per future
  cycle with room ("Cycle 21 has room for 2: graduate issues into it from cycle 22."), with the Vault as the
  source for the last cycle and the current cycle left out. A save that clears a cycle sets none, so it
  prints no totals. Capacity is the mean of the last `completedScopeHistory` value over the last three cycles that
  completed 3 or more issues (cycles 12 to 17 show 0 or 2 and are skipped), read through the GraphQL API
  with `$LINEAR_API_KEY`. A cycle's count leaves out Duplicate, Canceled and Retired issues. The current
  cycle, a past cycle, and the cycle the issue already sits in pass. An issue in the Open Source Release
  project is denied any cycle. An API failure or a missing key allows the save, with a note on stderr.
  The project-spread preference of the rule stays judgment, not enforced. Tests, with
  `curl` stubbed on the PATH: `hooks/tests/cycle-capacity.test.sh`. Register it under the `mcp__linear__.*`
  `PreToolUse` matcher beside `caps.sh`, and under the `mcp__linear__save_issue` `PostToolUse` matcher.
- **injection-guard.sh** (`PostToolUse` / `WebSearch`, `WebFetch`) — injects a
  standing untrusted-content directive (+ per-invocation nonce, + structural
  injection-pattern warnings from the SH-199 pattern set) as
  `hookSpecificOutput.additionalContext`. Unlike the OpenCode
  `tool.execute.after`, Claude Code PostToolUse hooks cannot rewrite the tool
  result text in place; `additionalContext` is fed back to the model alongside
  the result and achieves the same "treat this as untrusted, here's why"
  effect. Always succeeds — a broken guard must not break the tool call.
- **review-verdict-guard.sh** (`PreToolUse` / `Bash`) — blocks
  `gh pr review --comment --body <nonempty>` (a commented verdict on the
  conversation tab, the self-approval trap) and `gh api .../reviews` with
  `-f body=` but no `-f comments=` (the REST-equivalent trap).
- **scripts/memory/usage-hook.sh** (`PostToolUse` / `Read|Skill`): appends a line to
  `usage/usage.jsonl` when a memory-bank `.md` file is read or a skill is loaded, so `/sleep` can see
  what is used. Lives under `scripts/memory/` with `scan.sh` (which logs `surfaced`),
  `usage-report.sh` (the reader) and `usage-lib.sh`. Registered in `~/.claude/settings.json`, not
  the volley repo, so it covers sessions in any cwd. Never blocks, prints nothing, runs no git.
  Tests: `scripts/memory/test-usage-hook.sh`.

## Verified

Each script was pipe-tested standalone with synthetic stdin JSON matching the
Claude Code hook input schema (deny/block and allow cases for every branch);
see the session that authored this port for the exact invocations. All fired
correctly.

Note: testing in this environment's interactive shell surfaced a `grep` shell
function shim (from a Claude Code snapshot) that aliases `grep` to `ugrep` and
subtly changes `-q` behaviour against pattern literals like `$'\n'`. That
shim is a testing-environment artifact only — it does not exist in the plain
`bash` process the hook runner spawns — but `git-guards.sh`'s chained-`rm`
check was rewritten to use a bash `[[ == *pattern* ]]` newline test instead of
`grep -q $'\n'` anyway, since it is strictly more portable.

## Dropped (not ported, matching the OpenCode plugins/README.md)

- **agent-list.js / swarm-dispatch.js** — Claude Code's native `Agent` tool
  already does background parallel dispatch; the OpenCode swarm-dispatch
  mechanism these replaced is unneeded here.
- **require-background-agent** — was already dropped in the OpenCode port
  (OpenCode's `task` tool has no background flag). Not revisited since Claude
  Code's `Agent` tool has native background dispatch directly.
- The six memory-injection hooks (inject-priority-memory,
  inject-latest-handoff, inject-memory-crown, inject-memory-crown-test,
  memory-correction-signal, memory-file-char-cap) — dropped by design
  upstream (read-on-demand via the memory trunks, not injection).

## Flagged for human review

- **injection-guard.sh**: the exact `tool_response` shape for `WebSearch`/
  `WebFetch` (string vs. `{output}` vs. `{content}` vs. `{result}`) was not
  confirmed against a live tool_response payload; the script tries several
  plausible shapes defensively. If none match, the directive still fires
  (nonce + standing warning) but the structural pattern scan silently finds
  nothing to scan and only the standing directive is injected. Confirm the
  real shape and simplify the extraction once known.
