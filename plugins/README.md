# OpenCode guard plugins

Enforcement hooks ported from the Claude Code `.claude/hooks/` set to OpenCode
plugins. Each `tool.execute.before` handler throws to deny a tool call (OpenCode's
equivalent of Claude's `permissionDecision: "deny"`); the thrown message is the
reason the agent sees. All fail open: a guard that cannot parse its input does
not throw.

Mounted into a project by symlink: `volley/.opencode/plugins -> ../volley-ai/plugins`
(gitignored in volley, so a clone without this repo alongside gets no dangling link).

## Files

- **josh-quote-guard.js**, **followup-cap.js**: run the Python hooks of the same
  name on each `subagent`, `task` and `swarm_dispatch` brief. `lib/claude-transcript.js` writes the session in
  Claude Code's transcript shape, so one script judges both harnesses. A `subagent` call with a
  `sessionID` is the follow-up. Our plugins send their prompts (swarm reports, `battle-check:`, `state-check:`)
  through `lib/plugin-prompt.js`, which marks them, so a marked prompt, a synthetic message and an automation
  are not from Josh. The `question` tool's answers count as messages from him. A session that cannot be read
  lets the call through. Gaps against Claude Code: earlier OpenCode sessions are not searched, and the session
  context holds no compacted messages, so a quote from before a compaction is denied. A child session's own
  dispatches pass. Tests: `plugins/tests/brief-guards.test.js` and `hooks/tests/brief-guards.test.sh`.
- The two brief plugins are **off** unless OpenCode starts with
  `VOLLEY_BRIEF_PLUGINS=1`, until their battle passes. The switch is in `lib/brief-switch.js`, read at setup.
- **git-guards.js**: Bash command gates built on the same classifier as the
  Claude hook. `commandRules` calls `hooks/command-rules.py`, which parses the
  command the way a shell would, so quotes, comments and commit messages are
  data. `deleteVerdict`/`deleteDecision` return `allow` (a standalone scratch
  rm only), `deny` (any other delete) or `none`, covering the
  same delete set as the hook, including `git clean` (not a dry run), `rsync`
  that removes files, `mv` into `/dev/null`, inline deleting code, and a shell
  running a deleting string through `-c`, `eval`, a pipe, a here-string or a
  heredoc. `pushToGameMain` denies a push to main/master outside volley-ai and
  office, following a `cd`, `pushd` or single `-C` and judging each git by the
  repo it targets, worktrees included. The plugin throws on deny.
  Tests: `plugins/tests/git-guards.test.js`.

  Known gaps: pushes the shell hook denies because they may reach main (`--all`,
  `--branches`, a brace or extglob refspec) are allowed here, as is a bare
  `git push` in both, and `--force` or `--delete` pushes are left to
  GitHub's rules on main (`pull_request`, `non_fast_forward`, `deletion`), so
  the hook is defence in depth. When git cannot run (missing from PATH), a push
  cannot be resolved to volley-ai or office and is denied.
- **em-dash.js** — bans U+2014 and the spaced-hyphen prose connector on prose
  surfaces (bash prose-writing commands, edit `newString`, write `content`,
  Linear/PR text). Ported from `em-dash-pre-tool.sh`.
- **caps.js** — the five output-length caps: Linear issue body (600), Linear
  comment (300), synthesis verdict body (300), reviewer inline comment (300), PR body (800).
  The synthesis and PR body caps run `hooks/caps.py`, so `hooks/README.md` holds their rules.
  An issue body also holds at most 4 acceptance criteria, counted as
  `hooks/caps.py` counts them. The issue tools are save_issue, CreateIssue and UpdateIssue (a description
  string or a `replace` operation is capped), and the comment tools are
  save_comment, PostComment and EditComment. After an issue body edit
  (`description` or `patch`), it measures the saved description when the result
  carries it and prepends a warning when it exceeds 600 characters or 4 criteria; it does
  not read a patch back from Linear, which `hooks/caps.py` does. Tests:
  `plugins/tests/caps.test.js`.

- **lib/**: helpers the plugins share. `run-script.js` runs a hook script with a
  JSON payload and resolves its JSON answer, or null on any failure, and
  `tool-result.js` prepends a note to a completed tool result. Tests:
  `plugins/tests/run-script.test.js` and `plugins/tests/tool-result.test.js`.
- **cycle-capacity.js**: runs `hooks/cycle-capacity.py` on Linear issue saves.
  `execute.before` throws the hook's deny reason for an over-capacity save, and
  `execute.after` (a completed save only) prepends the hook's running totals to
  the result. The tools are `linear_save_issue`, `linear_CreateIssue`,
  `linear_UpdateIssue` and `linear_BulkUpdateIssue`, sent to the hook as
  `mcp__linear__<tool>`. A hook that crashes, times out (60s) or prints
  nothing readable lets the save through. Differences from Claude Code: the
  totals arrive inside the tool result, not as separate context, and the
  hook needs `LINEAR_API_KEY` in OpenCode's environment, or it allows every
  save unchecked. Tests: `plugins/tests/cycle-capacity.test.js`.

- **code-style-skill-gate.js**: denies an edit or write of a `.gd`, `.tscn`,
  `.gdshader` or `.gdshaderinc` file unless the `code-style` and
  `code-comments` skills each loaded, or had their `SKILL.md` read, within the
  last hour. A `.tscn` needs only `code-style`. Each stamp is keyed on
  `event.sessionID` when the event carries one, and falls back to a shared
  stamp. Mirrors `hooks/code-style-skill-gate.sh`. Not yet seen firing in a
  live OpenCode session, for a minion or the dispatcher.

- **battle-check.js**: re-prompts once at `session.idle` when a PR opened this
  session (any title type) has no reviewer dispatched; a piped create falls back to
  the open PR for its `--head`/`-H`. A reviewer also counts when its brief names the
  PR's whole head branch (bare, after `origin/` or as the tip of a git range, never `main`), at any position in the session. Mirrors
  `hooks/battle-check.py`. Tests: `plugins/tests/battle-check.test.js`.
- **battle-reminder.js**: after a successful `gh pr create`, prepends a "battle it
  now" reminder to the bash result. Mirrors `hooks/battle-reminder.py`. Tests:
  `plugins/tests/battle-reminder.test.js`.

- **approve-cleanup.js**: after a completed bot-review APPROVE, runs
  `scripts/pr/remove-pr-worktree.sh` and prepends its report to the bash result.
  Mirrors `hooks/approve-cleanup.sh` and shares its parser, `hooks/approve-targets.py`. Tests: `plugins/tests/approve-cleanup.test.js`.

- **usage.js**: after a completed `read`, `skill` or `bash` tool call passes a cheap filter, it
  builds a Claude-shaped payload and runs `scripts/memory/usage-hook.sh`, so memory-bank reads,
  skill loads and bash `cat`/`head`/`tail` reads land in `usage/usage.jsonl` with the same node
  names and path rules as the Claude hook. The hook payload's `session` is the root OpenCode session, and a child
  session's `sessionID` becomes `agent_id` with `event.agent` as `agent_type` and `subagent`
  true. The hook's own startup reads are not tool calls, so they are not logged.
  Tests: `plugins/tests/usage.test.js`.

Verified firing in OpenCode (em dash, rm -rf, gh pr merge all blocked with the
ported messages).

## Dropped (not ported)

- **require-background-agent** — Claude forced `run_in_background: true` on every
  Agent dispatch. OpenCode's subagent dispatch is the `task` tool and has NO
  native background flag (upstream feature request #5887/#15069); it blocks
  synchronously by design. The flag this hook required does not exist here, so
  there is nothing to enforce. Revisit if/when OpenCode adds background subagents.

- The six memory-injection hooks were dropped earlier by design (read-on-demand,
  not injection): inject-priority-memory, inject-latest-handoff, inject-memory-crown,
  inject-memory-crown-test, memory-correction-signal, memory-file-char-cap.

## TODO (underdocumented OpenCode API)

- **injection_guard** — Claude PostToolUse on WebSearch/WebFetch prepended an
  untrusted-content directive (+ nonce, + structural injection-pattern warnings).
  Needs OpenCode's `tool.execute.after` context-mutation shape confirmed (the docs
  do not specify how to add context to a tool result). Until then the standing
  untrusted-content stance lives in the `untrusted-content` skill.
- **pr-mention-state-check** — Claude Stop hook: if a turn claimed a PR's state
  without a live `gh` read, block once to force a hydrate. Maps to `session.idle`
  + `client.session.prompt(...)` re-entry (reliable in the TUI, where Volley runs).
  Needs the exact idle-handler + client API confirmed before wiring.
