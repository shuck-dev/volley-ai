# Claude Code hooks

Enforcement hooks ported from the OpenCode `volley-ai/plugins/*.js` set BACK to
Claude Code hooks. The ported hooks are Python scripts invoked directly; the
remaining hooks stay shell scripts. The shape matches the original Claude hooks
these plugins were themselves ported FROM: em-dash-pre-tool.sh,
block-pr-merge, git-rebase-ask, rm-permission-reason, linear-issue-body-cap,
linear-comment-body-cap, synthesis-body-cap, reviewer-inline-comment-cap,
injection-guard.sh, pr-mention-state-check.sh).

This port is informed by the OpenCode JS, which is battle-tested and includes
fixes/refinements beyond the original shell hooks, not re-derived from
scratch.

Each script reads the Claude Code hook JSON on stdin (`.tool_name`,
`.tool_input`, `.tool_response`, `.transcript_path`, etc.) and writes a
decision JSON to stdout. Fail open: unparsable input, or a tool
the guard does not recognise, allows. The exception is `injection-guard.py`, which fails loud for the
web tools it guards.

## Files

- **git-guards.py** (`PreToolUse` / `Bash`, rules in `command-rules.py`): every rule judges
  the parsed command, never the raw text. `command-rules.py` splits the line with
  `runner-pipe-guard.py`'s scanner (quotes, `$(...)`, backticks, `( )` and `{ }` groups,
  heredocs, comments, wrappers such as `sudo`, `env`, `nice`, `timeout`, `time`, `setsid`, `ionice`, `busybox`,
  `flock`, `watch`, `command`, `xargs`, and `bash -c` strings)
  and prints a JSON verdict that `git-guards.py` and `plugins/git-guards.js` both read, so the
  rules live once. A quoted string, a comment, a commit message (`-m`, `-F`), a grep or rg pattern,
  echo or printf text, a heredoc body fed to `cat` and an output redirect (`>/dev/null`,
  `2>/dev/null`, `&>/dev/null`) are data and trigger nothing. Quotes and backslashes are removed
  first, so `'rm' foo`, `\rm foo`, `r''m foo` and `"rm" foo` are still rm.
  Fails open when `command-rules.py` errors, and lets through what it cannot read: a variable or
  expansion as the command word (`$RM foo`), an `eval` of an expansion, a command that does not parse. The guard is soft on
  purpose, so it catches the clear cases and leaves the rest.
  - **Push to main/master** outside `volley-ai` and `office`, which commit straight to main (not `--force`/`--delete`): the
    parsed `git push` that sends a ref to main or master is the gate, in any refspec spelling
    (`main`, `HEAD:main`, `x:main`, `+main`, `refs/heads/main`, `heads/main`, `:main`, behind `-u`,
    `--set-upstream` or `-o <option>`), and so is `xargs ... git push`. A push that may reach main is denied
    outside those two repos and passes inside them: `--all`, `--mirror`, a refspec with a `*`, and a refspec that is a
    variable or a command substitution (`$BR`, `"$(git branch --show-current)"`). The JS twin lets those through. Each push
    is judged by the repo its own git runs in, matched by git common directory so a linked worktree counts as its repo, following `cd`, `pushd`, subshells and `-C` in order,
    in `hooks/guardlib/walk.py`'s `Walk`. The walk still reads its text one segment at a time; it fails
    closed, so an unresolved directory or a construct it cannot follow counts as outside. The branch
    guard below uses the same walk to find where a branch is created.
  - **rm**: a chained rm (the line holds more than one command, counting substitutions, pipes and
    groups) and an `rm` with a recursive and a force flag in any spelling deny. An `rm` that is
    non-recursive and names only scratch files qualifies, when the line holds no `<` or `>` at all. A scratch file's basename holds `zz` (the
    name for files Claude will not commit), or its absolute path sits in a session scratchpad once symlinks resolve,
    with no glob, variable or `..`. A line made only of such rm commands is allowed with no
    prompt, and a scratch rm sharing the line with another command is denied. A recursive rm of a minion's own zz scratch also passes with no prompt: `rm -r`, `-R` or `--recursive` (with
    `-v`, `-i`, `-I` only, never `-f`), alone on the line with no `<` or `>`, every target an absolute path inside
    `/home/josh/gamedev/volley-worktrees/<worktree>/` or a session scratchpad
    (`/tmp/claude-1000/.../scratchpad/`) whose basename starts with `zz`. A glob, `~`, a variable, a `..`, the worktree
    or scratchpad root itself, and a target or parent that is a symlink resolving outside those roots are denied.
    Any other rm, `rmdir`, `unlink`, `shred` and `find -delete` or `find -exec rm` are denied. The hook denies
    rather than asks because a prompt holds the work until Josh answers. The reason tells Claude to use `git rm` for a
    tracked file, and otherwise to give Josh the command to run with `!` and carry on. The user settings must hold no
    `Bash(rm:*)` ask rule, which would override the hook's scratch allow. A commit message that says rm passes.
  - **Other deleters** are denied: `git clean` with any flags (a dry-run `-n` or
    `--dry-run` stays without a decision; the word after `-e` or `--exclude` is a pattern, so
    `git clean -f -e -n` is still denied), `rsync` with `--remove-source-files` or `--del`/`--delete*`,
    `mv <anything> /dev/null` (a `>/dev/null` redirect is not an argument), and inline code that
    deletes. Inline code is the `-c` or `-e` string, or the heredoc body, of an interpreter
    (`python`, `node`, `deno`, `bun`, `ruby`, `perl`), and only a delete call counts
    (`os.remove`, `os.unlink`, `os.rmdir`, `shutil.rmtree`, any `.rm(`, `.rmdir(` or `.unlink(` call
    with or without `Sync`, a bare `rmSync(`, `rmdirSync(` or `unlinkSync(`): `open(p, 'w')` does not.
  - **A shell run from a string** is judged by the commands inside it, so `bash -c 'rm -rf x'` denies and
    `sh -c 'git clean -fd'` does too, and a harmless string passes. The real string is found past
    options (`-lc`, `-o NAME`, `-x`), behind `env`, `sudo`, `timeout` or `flock`, in `find -exec`
    and after `xargs` options. The arguments of `eval` are joined with spaces and read the same way
    (`eval "rm -rf x"` denies, `eval "$CMD"` is let through). `ksh`, `fish` and `csh` are read like `sh`. Positional parameters
    in the string (`$1`, `$@`) are filled from plain operands after it, so `sh -c '"$@"' _ rm x` is denied. A
    string the guard cannot read in full (an outer expansion, a placeholder, `shift` or `set`, a missing
    string) is read as far as it goes and is never denied for being unreadable. Text piped, here-stringed or
    heredoc-fed into a shell that reads its commands from it (`curl x | sh`, `wget -O- x | bash`,
    `cat x | sudo bash`, `bash -s`) is denied, since the text is data the guard cannot judge until a shell runs
    it. A pipe into `xargs` feeds `xargs`, and input into a shell given a script file or a string is
    data, so `cat x | bash script.sh` gives the verdict of `bash script.sh`.
  - **Git and gh**: `git rebase` (`--abort`/`--quit` pass), a new branch (`checkout -b`, `switch -c`,
    `branch`, `worktree add -b`) with a Linear id or a malformed `feature/` name (volley-ai and
    office are exempt, and a creation the walk cannot place is not exempt), `gh pr close`, `gh pr comment`,
    `gh issue comment`, `gh pr review`, a `gh api` write to a comments, reviews or replies endpoint,
    and `git commit` with `--no-verify` or `-n` (a short cluster such as `-sn` counts; the value of
    `-m` or `-F` does not).
  A command this guard does not model, such as `ssh host rm -rf x`, `docker exec box rm x` or
  `awk '{print}' rm`, is let through.
  The command after `find -exec` is read like a top-level command, so `find . -exec sh -c "rm -rf x" \;` denies.
  Inline code is denied when it starts a program that names a deleter (`os.system('rm x')`,
  `subprocess.run(['rm', 'x'])`, `execSync('rm x')`) and for perl's `unlink`.
  Not covered, on purpose: a deleter inside a string handed to another program (`ssh host 'rm -rf x'`,
  `awk 'BEGIN{system("rm x")}'`), an alias that holds one (`alias r=rm; r -rf x`), a script file that deletes
  (`bash clean.sh`, `source ./clean.sh`, `./clean.sh`), an import alias, and a deleter reached from a heredoc
  body fed to an interpreter other than through the delete calls above. A deleter given as an option value
  is not read either: `sort --compress-program=rm`, `tar --to-command=rm`, `rsync -e rm a b`, and a git alias
  (`git -c alias.x='!rm -rf y' x`). The quoted-string, alias, script-file, option-value and awk
  gaps have rows in the shell tests whose names end in `known gap`.
  Denies via `hookSpecificOutput.permissionDecision`. Tests:
  `hooks/tests/git-guards.test.sh` and `plugins/tests/git-guards.test.js`.

  Known gaps: a bare `git push`, a push that names no refspec, and any push with `--force` or `--delete`
  pass the gate (`git push --force origin main`, `git push origin main --delete`).
  The directory walk (`hooks/guardlib/walk.py` `Walk`, `plugins/git-guards.js` `walkCommands`) is the one part
  that still reads raw command text, one segment at a time, to place each push and branch creation.
  GitHub's rules on volley main (`pull_request`, `non_fast_forward`, `deletion`) reject direct pushes, force pushes and deletes for everyone, so those pushes fail on the server, and the hook is defence in depth.
- **pr-skill-gate.sh** (`PostToolUse` / `Skill`, `PreToolUse` / `Bash`): loading
  the `pr` skill stamps the time, and `gh pr create`, or `gh pr edit` setting a
  title or body, is denied unless that stamp is under 15 minutes old. Label,
  reviewer and ready-state edits pass. Registered in the volley repo's
  `.claude/settings.json`. Tests: `hooks/tests/pr-skill-gate.test.sh`.
- **code-style-skill-gate.sh** (`PostToolUse` / `Skill`, `Read`, `PreToolUse`
  / `Edit|Write`): loading the `code-style` or `code-comments` skill, or a Read
  of its `SKILL.md`, stamps the time for that skill. An Edit or Write of a `.gd`,
  `.gdshader` or `.gdshaderinc` file is denied unless both stamps are under an
  hour old, and a `.tscn`, which holds no comments, needs only `code-style`. The
  refusal names only the missing or stale skills. The Read stamps because a
  subagent has no Skill tool and reads skills by path. Each stamp is keyed on
  `session_id` and `agent_id`, so every subagent loads the skills itself. Hooks fire on subagent tool calls: the
  usage log records them with `agent_id`, and the `pr-skill-gate` stopped two
  subagents on 2026-12-06. A `.gd` written through Bash passes ungated.
  Registered in the volley repo's `.claude/settings.json`. OpenCode mirror:
  `plugins/code-style-skill-gate.js`. Tests:
  `hooks/tests/code-style-skill-gate.test.sh`.
- **linear-issue.py** (loaded by path, not registered): shared by the Python Linear issue hooks (`caps.py`,
  `cycle-capacity.py` and `issue-move-gate.py`). `is_issue_save_tool` names the three tools that save an issue (`save_issue`,
  `CreateIssue`, `UpdateIssue`), `is_bulk_update_tool` and `bulk_issue_ids` handle `BulkUpdateIssue`'s
  `issues: [{id}]` list, `save_fields` reads a save's team, project, cycle and labels in one shape from either
  input style, and `graphql` is the API call. The connector renamed its tools once already, and a hook keyed on
  a stale name stops firing without any error.
- **issue-rule-gate.sh** (`PostToolUse` / `Read`, `PreToolUse` / `mcp__linear__(save_issue|CreateIssue|UpdateIssue)`): a Read of
  `trunk_dev_cycle/feedback_when_work_earns_an_issue.md` stamps the time, and a Linear issue create (a `CreateIssue`,
  or a `save_issue` with no `id`; an `id` makes an update, and `UpdateIssue` always updates, so both pass) is denied unless that stamp is under an hour old. The deny
  names the file and says Josh's say-so still files the issue, and it fires when the file is absent too. Each stamp is keyed on
  `session_id` and `agent_id`. Registered in the volley repo's `.claude/settings.json`. Tests:
  `hooks/tests/issue-rule-gate.test.sh`.
- **reminder-window.sh**: the shared window for reminder hooks, sourced by `code-style-skill-gate.sh` and
  `issue-rule-gate.sh`. One hour is the default for reminder hooks. Josh, 2026-12-17: "for reminder hooks 1h is
  default". `pr-skill-gate.sh` and `memory-scan-gate.sh` keep their own 15 minutes: they gate a write, not a reminder.
- **battle-check.py** (`Stop`): blocks the stop once per PR when this session
  opened it (any title type) and dispatched no reviewer agent naming its number
  afterwards, or its head branch at any point. The branch counts whole, bare, after `origin/` or as the tip of a git range. `main` never counts as a head branch. A reviewer counts when it is started with the Agent tool or sent
  the PR by SendMessage. A create piped through `| tail` leaves no URL, so the number falls
  back to the open PR for the create's `--head`/`-H` (`gh pr list --head`, `-R` honoured); with no `--head` it names no number, since the payload cwd is the session's, not where the command ran. A sweep gets its one
  path-matched reviewer like any off-stream PR. It sees a reviewer go out, not the battle
  finish, and not a PR a minion opened. Fails open on any error reading the transcript. Registered in the
  volley repo's `.claude/settings.json`. Tests: `hooks/tests/battle-check.test.sh`.
- **push-battle-check.py** (`Stop`): blocks the stop once per commit when a push to `origin/main` of volley-ai
  or office touches `skills/`, `agents/`, `minions/`, `hooks/`, `plugins/` or `scripts/` and no reviewer brief in
  the session names it, by hash or inside a range written `a..b` or `a to b`, where either end may carry `~N` or `^`. A `memory-reviewer` brief counts for a commit whose tooling changes are all in `skills/`, `agents/` or `minions/`. Only a `git push` subcommand counts, read by `guardlib`'s shell parser. A push is the session's when its `origin/main` reflog
  entry lands within 15 minutes after a `git push` command of the session or one of its minions. It reuses
  `battle-check.py`'s reviewer list and stamps. Gaps: a push run only from inside a script is not seen,
  another session's push inside that window is counted, and a hash counts as reviewed wherever a brief names it, one it
  says to ignore included. Not registered in any settings file, and no OpenCode
  twin. Fails open. Tests: `hooks/tests/push-battle-check.test.sh`.
- **battle-reminder.py** (`PostToolUse` / `Bash`): after a successful
  `gh pr create`, whatever the title type, injects `additionalContext` telling
  the dispatcher to load the battle skill and battle the PR before the turn
  ends. The PR number comes from a pull URL in the tool response, else
  the open PR for the create's `--head`/`-H` (never the cwd's branch), else the text says "the PR just opened".
  Never blocks; fails open. OpenCode mirror: `plugins/battle-reminder.js`.
  Tests: `hooks/tests/battle-reminder.test.sh`.
- **approve-cleanup.sh** (`PostToolUse` / `Bash`): after a successful
  `gh workflow run bot-review.yml` with `event=APPROVE` and `pr=<n>`, runs
  `scripts/pr/remove-pr-worktree.sh <n>`, once for each such run in the command: restores `.import` churn, removes the
  PR head branch's clean worktree (double `--force`, the harness locks them) and
  deletes the `worktree-agent-*` branches at its commit. A dirty worktree, the
  main tree and a branch with no worktree are left alone. `approve-targets.py` reads
  each run on its own through `scannerlib`, so quoted text and heredocs never count. A run after `||`, inside a
  `then` or `else` branch or aimed at another repository with `-R`/`--repo` is skipped. Reports one line per action as `additionalContext`;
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
- **comment-clause-reminder.py** (`PostToolUse` / `Edit|Write`): when an Edit or Write of a `.gd`, `.gdshader`,
  `.gdshaderinc`, `.py`, `.sh` or `.js` file adds a whole-line comment with a padded clause after a comma, injects
  `additionalContext` quoting up to three such lines and asking whether the clause gives a unit, a limit, a return
  value, the reason itself, or what null or an odd value means. A clause is padded when it opens with a word ending in
  "-ing" or "-ed" (not "returning", "doing nothing", "string", "spring", "swing", "bring" or a "-thing" word) or with one of the openers in `PADDING_OPENER`, such as "with",
  "which" or "seen". In a `#` or `//` comment, "so", "as", "since" and "because" stay quiet. A clause holding a number,
  a unit, a limit, null, None, INF, empty or unset stays quiet. Shaders and JavaScript are read by `//`, the rest by
  `#`. An Edit's added lines are those of `new_string` missing from `old_string`. A Write's are those missing from
  `tool_response.originalFile`, and a Write that sends no such string is read only when it created the file. Trailing
  comments and docstrings are not read, but a `#` line inside a multi-line string is read as a comment. Never blocks,
  and a crash prints its traceback to stderr and exits 0. Registered in `~/.claude/settings.json`, and no OpenCode twin.
  Tests: `hooks/tests/comment-clause-reminder.test.sh`.
- **em-dash.py** (`PreToolUse` / `Bash`, `Edit`, `Write`,
  `mcp__linear__.*`) bans U+2014 and the spaced-hyphen prose connector
  (`word - word`) on every prose-writing surface. Bash is scanned only when the
  command writes prose to a permanent surface (commit, `gh pr create/edit`,
  redirect/heredoc into a text file), since a bash command otherwise
  legitimately contains a dash as a search pattern. Even then, a lone dash that
  is shell syntax (a stdin argument after a flag, or one feeding a heredoc,
  redirect or pipe) is ignored. A heredoc body fed to an interpreter
  (`python3 - <<EOF`, `node`, `awk`) or redirected into a code file is code:
  only the em-dash check reads it, and a commit or PR later in the same
  command is still scanned. A shell heredoc (`bash <<EOF`) stays prose, since
  it can hold a commit. On the line opening an interpreter's heredoc, the
  stdin dash before its arguments (`python3 - "$1" <<EOF`) is shell syntax too.
  A bullet inside a blockquote is a list marker and
  passes; prose hyphens in the same line still count. In Edit and Write, inline code spans and fenced
  blocks are code, so only the em-dash check reads them. Edit scans only
  `new_string`, never `old_string` (matching a dash to remove it is the cure,
  not the violation). Tests: `hooks/tests/em-dash.test.sh`, run by pre-commit
  when anything under `hooks/` changes.
- **caps.py** (`PreToolUse` / `mcp__linear__(save_issue|CreateIssue|UpdateIssue)`,
  `mcp__linear__(save_comment|PostComment|EditComment)`, `Bash`) — the five output-length caps: Linear
  issue body (600), Linear comment body (300), synthesis verdict body via
  `gh ... bot-review.yml -f body=` (300), reviewer inline comment via
  `gh api pulls/.../{reviews,comments}` POST body (300). Claude's MCP tool
  names are already fully qualified, so this uses exact tool-name matches
  rather than the loose `/linear/i` regex the OpenCode plugin needed. An issue body also holds at most 4
  acceptance criteria: the unindented `- `, `* ` or numbered items under an "Acceptance criteria" title, up to the
  next heading or bold line. The title is a heading, a bold line (underlined with `<u>` or not) or a plain line.
  A plain label such as `Notes:` does not end the section, so bullets under it still count. A body over both limits
  gets one message naming both. It also
  runs on `PostToolUse` / `mcp__linear__(save_issue|CreateIssue|UpdateIssue)`: after a body edit
  (`description`, a `patch` operation, or the old `patch` field), it measures the saved description in the response
  and blocks with a fix-it instruction when it exceeds 600 characters or 4 criteria, since a patch
  carries no full body to pre-check. A `CreateIssue` response carries no description, but its input held the whole
  body, which the PreToolUse check measured. `UpdateIssue` sends `issue: {id}` and a `description` that is a string or a list of `patch` and `replace`
  operations: a string or a `replace` value is measured before the call, and a `patch` operation reads the saved
  description back from Linear by `issue.id`, passing unchecked with a stderr note when `LINEAR_API_KEY` is unset. The fifth cap is the PR body (800), on `gh pr create` and `gh pr edit` when they set one
  with `--body`, `-b`, `--body-file` or `-F`. It counts the whole body, trailing blank space aside, and only the part above a
  `---` line, so a dependabot body under our fixes is not counted. A body it cannot read before the call (a missing file, a
  file an earlier part of the command may write, which is any that names it but `wc`, `cat`, `head`, `tail`, `grep` or
  `ls` with no output redirect to it, a variable, a substitution other than a lone `cat` heredoc) passes
  with a stderr note. The synthesis cap reads the `body` input
  of a `gh workflow run bot-review.yml` the same way, counting every character, line breaks included.
  `hooks/guardlib/gh_bodies.py` reads both from the command with the guards' shared parser. Tests: `hooks/tests/caps.test.sh`.
- **runner-pipe-guard.py** (`PreToolUse` / `Bash`): denies a project
  runner whose output is piped into another command: `watch-ci.sh`, `watch-merge.sh`, any `.ci/**.sh` or
  `.ci/**.py` check (so `run_gut.sh` and `gut.sh`) and `lefthook run`. A pipe swaps the runner's exit code for
  the last command's and lets `tail` cut the failed-check list, which read as a green CI on 2026-12-13. The
  scanner splits the line like a shell (quotes, `$(...)`, backticks, `( )` and `{ }` groups, heredoc bodies,
  comments), skips env assignments and wrappers (`bash`, `timeout`, `env`, `nohup`, `bash -c '...'`), and
  looks only at the command word, so `grep watch-ci.sh | head` and `$(git rev-parse HEAD | head)` as an
  argument pass. It passes a runner unpiped, redirected to a file (`> f 2>&1`), followed by `; echo exit=$?`,
  or with stdout redirected before the pipe. The `|&` operator is denied even then. Fails open on unparsable
  input. Tests: `hooks/tests/runner-pipe-guard.test.sh`.
- **sleep-guard.py** (`PreToolUse` / `Bash`): denies a Bash command that runs
  `sleep`: bare, after `;`, `&&`, `||`, `|` or a newline, inside `$(...)`, backticks, a loop body or
  `bash -c '...'`, and through `timeout`, `nohup`, `env` or an absolute path. Waiting on GitHub with a sleep
  guesses at the delay; the deny names `scripts/pr/watch-ci.sh <pr> <sha>`, `scripts/pr/watch-merge.sh` and
  `gh event listen`, run in the background. It loads runner-pipe-guard.py's scanner, so both guards split a
  line the same way, and it reads only the command word: `grep sleep f`, `scratchpads/sleep/`, `sleeper`,
  `--sleep 5` and a commit message mentioning sleep pass. It gates the Bash tool call only, so a script that
  sleeps inside (`watch-ci.sh`) is unaffected. Fails open on unparsable input. Tests:
  `hooks/tests/sleep-guard.test.sh`.
  It does not catch, by design: `sleep` reached through `xargs`, `eval`, an unknown wrapper such as `setsid`,
  a script piped or here-stringed into a shell, or an interpreter (`python3 -c`). The guard targets the habitual
  `sleep N`.
- **foreground-guard.py** (`PreToolUse` / `Bash`): denies a foreground call that runs `capture.sh`, `run_gut.sh`,
  or `godot` with `--import` or `--headless`, since the run holds the user's messages until it ends. The deny asks
  for the same command with `run_in_background: true`, and a call that sets it passes. It uses the scanner of
  `runner-pipe-guard.py` (`hooks/scannerlib/`) and reads only command words, so quoted text, a commit message, a
  grep pattern and a file path argument pass. It sees through `timeout`, `env`, `nohup`, assignments, chains,
  `$(...)`, `bash script.sh` and `bash -c '...'`. `git commit`, `git push` and `gh` are left alone, though a commit
  may run the suite. A subagent can run a command in the background too: it gets the notification and reads the
  output file. Fails open on bad input. Not registered in any settings file, and no OpenCode twin.
  Tests: `hooks/tests/foreground-guard.test.sh`.
  It does not catch, by design: `.ci/gut.sh`, `lefthook run`, a script that runs Godot inside, and a slow command
  reached through `xargs`, `setsid`, `xvfb-run`, `flock` (`flock l godot --import`), `eval` or a script piped into
  a shell. Nor does it catch a sourced script (`source .ci/run_gut.sh`, `. ./.ci/run_gut.sh`), a shell option that
  takes a value (`bash -o pipefail .ci/run_gut.sh`) or a variable as the command word (`$GODOT --headless`).
  `bash -n` on one of the two scripts is denied, though it only checks syntax.
- **command-length-guard.py** (`PreToolUse` / `Bash`): denies a command over 400 characters, for the dispatcher and
  every minion, so each permission prompt can be read at a glance. The deny asks for one step per Bash call. The message of
  a `git commit`, and a title, body or notes given to `gh`, is not counted, a heredoc message included. It reads each
  command through `guardlib`'s shell parser, so the same flag on another program is counted, and so are steps run by a
  substitution inside a message. A script in a heredoc is counted. It cannot see steps moved into a script file, which the deny tells the agent
  not to do. Fails open. Tests: `hooks/tests/command-length-guard.test.sh`.
- **issue-move-gate.py** (`PreToolUse` / `mcp__linear__(save_issue|UpdateIssue|BulkUpdateIssue)`): answers `{}` to an
  `UpdateIssue` that holds only `issue` plus `state`, `cycle` and an `assignee` with Josh's id, and asks for any other key
  or assignee. `UpdateIssue` is in `permissions.ask` in `~/.claude/settings.json`, so every update prompts, moves
  included. The ask is the second guard if that rule is dropped, and it fails closed: unparsable input asks. On all three
  tools it denies a move to Dispatched (by name, the `started` type or a state id) when the call names no assignee and
  the issue has none, or sets `assignee` to null, and gives the field to add. Each lookup times out after 3 seconds. A
  failed one never denies, and ends a bulk move's lookups.
  Any other tool answers `{}`. Register it under the `mcp__linear__(save_issue|CreateIssue|UpdateIssue|BulkUpdateIssue)`
  `PreToolUse` matcher in `volley/.claude/settings.json`. Tests: `hooks/tests/issue-move-gate.test.sh`.
- **cycle-capacity.py** (`PreToolUse` / `mcp__linear__(save_issue|CreateIssue|UpdateIssue|BulkUpdateIssue)`): denies a save that sets `cycle` to a
  future cycle already at or over capacity, and names the first later cycle with room, or the Vault when
  none has. It also denies the inverse: a save into a later future cycle while an earlier upcoming cycle
  (after the current one, before the target) is under capacity, naming the earliest such cycle. Under
  capacity means the count is below capacity, so 18 issues against 18.7 leaves room for one. A spike,
  labelled `spike` on the issue or in `labels` or `addLabels`, skips the earlier-cycle check: its
  one-cycle lookahead stays judgement, not enforced.
  Each future cycle aims for about 70% project issues and 30% no-project issues. A no-project issue is
  denied a future cycle with room once that cycle holds its no-project cap of counted issues: 30% of
  capacity, rounded, so 6 at a capacity of 18.7. Project issues are not capped. An issue with no project, or
  whose project the save clears to null, counts as no-project. For a no-project issue, the earlier-cycle
  check and the roll-forward advice skip a cycle at its no-project cap.
  Every deny ends with a running total of each upcoming cycle, current through last, one line each
  ("Cycle 20: 17 of 18.7, room for 2, no project 5 of 6"; room for N counts the issues that still fit
  under capacity). A save into a full future cycle passes as a swap when an issue moved out of that cycle in the last 60
  minutes to make way: the incoming project must have a strictly higher Linear project priority than the
  outgoing issue's project (1 Urgent to 4 Low, 0 none ranking below Low), or the outgoing issue has no
  project. The incoming project is the save's `project` (a name, id, slug or identifier) or the existing
  issue's. Each move out lets one issue in: the hook reads the recent `IssueHistory` cycle changes from
  Linear and subtracts every issue that entered the cycle in the window, so an issue moved out and back
  leaves no credit, and a completed, canceled or archived issue is no move out. A failed move lookup
  denies, with a note on stderr, and the earlier-cycle-with-room deny still applies. The deny of a full
  cycle names the incoming project's priority and lists up to 5 issues that could make way, no project
  first, then the lowest project priority, then the lowest issue priority.
  The same script handles `BulkUpdateIssue`, whose `issues: [{id}]` list moves every listed issue into
  one cycle. Each listed id is resolved through `issue(id: $id)`, which accepts a canonical id or an
  identifier, ignoring case; a repeated id, or two ids that resolve to the same issue, counts once. It
  reads each listed issue's current cycle, project, state and spike label, ignores Duplicate, Canceled
  and Retired issues, then counts only the movers not already in the target cycle. A batch is denied
  when any non-spike mover could go to an earlier cycle with room, when the movers exceed the target
  cycle's remaining room, or when the no-project movers plus issues already in the cycle whose project
  the save clears would exceed the no-project cap. A batch of issues all already in the target cycle
  passes. Clearing a project on a listed issue counts as no-project whether the issue moves or stays,
  and keeping an existing project is ignored for the cap. A missing or unreadable `issues` list
  fails open with a note on stderr, and so does any API failure. A bulk save into a full cycle cannot
  swap: the deny tells the caller to save fewer, or one at a time with `UpdateIssue`, which can take a
  swap.
  The same
  script also runs on `PostToolUse` / `mcp__linear__(save_issue|CreateIssue|UpdateIssue|BulkUpdateIssue)` and reports those totals as
  `additionalContext` after any save that sets a cycle, counting the issue just saved, so the live counts
  reach the model on an allowed save too. After the totals it adds a graduation reminder: one line per future
  cycle with room ("Cycle 21 has room for 2: graduate issues into it from cycle 22."), with the Vault as the
  source for the last cycle and the current cycle left out. Its no-project line says a no-project issue
  graduates only while the cycle holds fewer than the cap. A save that clears a cycle sets none, so it
  prints no totals. Capacity is the mean of the last `completedScopeHistory` value over the last three cycles that
  completed 3 or more issues (cycles 12 to 17 show 0 or 2 and are skipped), read through the GraphQL API
  with `$LINEAR_API_KEY`. A cycle's count leaves out Duplicate, Canceled and Retired issues. The current
  cycle, a past cycle, and the cycle the issue already sits in pass, except that clearing a project on an
  issue in a future cycle is checked against the no-project cap. An API failure or a missing key allows the save, with a note on stderr.
  The project-priority ordering and the cycle's project spread stay judgment; the no-project cap is
  enforced. `UpdateIssue` names the issue as `{issue: {id}}` and edits labels with `{type: add|remove, ids|labels}` operations, and only an add can make a spike. A cycle the hook cannot read or resolve allows the save with a stderr note, and a failed label lookup treats the issue as no spike. Tests, with `curl` stubbed on the PATH: `hooks/tests/cycle-capacity.test.sh`. Register it under the `mcp__linear__.*`
  `PreToolUse` matcher beside `caps.py`, and under the `mcp__linear__(save_issue|CreateIssue|UpdateIssue|BulkUpdateIssue)` `PostToolUse` matcher. Both `volley/.claude/settings.json` matchers that call `cycle-capacity.py`, and any other hook or doc keyed on the old three-tool list, must add `BulkUpdateIssue` too.
  The cycle is a number, name or id, or `{type: current|next|previous}`, `{id}` or `{date}` resolved against the team's
  cycles; the team is a key, name or id; a label given by id is looked up to find a spike.
- **injection-guard.py** (`PostToolUse` / `WebSearch`, `WebFetch`, tests in
  `hooks/tests/injection-guard.test.sh`): injects a
  standing untrusted-content directive (+ per-invocation nonce, + structural
  injection-pattern warnings from the SH-199 pattern set) as
  `hookSpecificOutput.additionalContext`. Unlike the OpenCode
  `tool.execute.after`, Claude Code PostToolUse hooks cannot rewrite the tool
  result text in place; `additionalContext` is fed back to the model alongside
  the result and achieves the same "treat this as untrusted, here's why"
  effect. The nonce is drawn fresh on every call, every string leaf of the response is scanned, and the
  patterns match without regard to case. When the scan fails it answers a static "injection-guard degraded"
  directive instead of `{}`, so a broken guard never reads as a clean result.
- **josh-quote-guard.py** (`PreToolUse` / `Agent|SendMessage`): a quote checker. A brief or message that quotes
  Josh as `Josh, <date or ISO time>[, any context]: "<words>"` is denied unless the words appear in something he
  sent that UTC day: a typed message, one queued mid-turn, or an `AskUserQuestion` answer or note. Only
  whitespace and one added full stop or comma at the end may differ, and part of a message is enough, cut at word
  boundaries. A `...` passes when each piece beside it has three words or more and all sit in order in one message.
  The deny prints the closest message of that day, or a stretch of a long one, ready to paste, when one shares at
  least half the quote's words in a row. It searches every transcript of the volley project and
  the calling session's own. The time is used only to find the day. Context opens with a comma or a bracket.
  A quote is skipped when its `Josh,` header starts inside backticks or a code block. Words after the closing
  quote are not part of it.
  It passes a quote dated before the oldest transcript, a quote that never closes, a minion's own calls and any
  error. Gaps: a claim with no quote passes, a second quote sharing one header is not read, a one-word quote
  matches any message holding that word, and words from a session of another project are not found.
- **followup-cap.py** (`PreToolUse` / `SendMessage`): a `memory-keeper` takes six follow-ups. The seventh, to its
  agent id or its name, is denied with "Send a fresh memory-keeper". The agent is found through the `Agent`
  call and result in the transcript, so one launched in another session is not counted. Refused messages do not
  count. A keeper whose launch brief has a line starting `Ledger:` keeps the review A/B ledger (one row per
  twin result) and is not capped. Only the launch brief is read, so a follow-up cannot exempt itself. Fails open.
  The two brief guards share `brieflib/` and `tests/brief-guards.test.sh`.
- **review-verdict-guard.sh** (`PreToolUse` / `Bash`) — blocks
  `gh pr review --comment --body <nonempty>` (a commented verdict on the
  conversation tab, the self-approval trap) and `gh api .../reviews` with
  `-f body=` but no `-f comments=` (the REST-equivalent trap). Tests: `hooks/tests/review-verdict-guard.test.sh`.
- **scripts/memory/usage-hook.sh** (`PostToolUse` / `Read|Skill|Bash`): appends a line to
  `usage/usage.jsonl` when a memory-bank `.md` file is read or a skill is loaded, so `/sleep` can see
  what is used. This Claude Code hook is registered in `~/.claude/settings.json`, not the volley
  repo, so it covers sessions in any cwd. The log is gitignored and local, and the first append
  creates it. OpenCode calls the same script through
  `plugins/usage.js`, which sends a Claude-shaped payload after candidate `read`, `skill` and
  `bash` tool hooks. Lives under `scripts/memory/` with `scan.sh` (which logs `surfaced`),
  `usage-report.sh` (the reader) and `usage-lib.sh`. Never blocks, prints nothing, runs no git.
  Tests: `scripts/memory/test-usage-hook.sh` and `plugins/tests/usage.test.js`.

- **skill-mirror-approve.py** (`PermissionRequest` / `Bash`): approves the copy of a changed skill into the working
  memory bank, which prompts whatever the allow rules say because `~/.claude` is a protected path. The whole command
  must be one `cp`, with at most `-r`, `-p` and `-a`, from files inside `volley-ai/skills/<name>/` to the matching
  folder, which must exist, or the same file under the bank's `skills/<name>/`, by absolute paths. Anything else, and any call in plan
  mode, gets no reply, so the prompt stays, and the hook never denies. That covers quoting, globs, variables, redirects, a second command, `..`
  and any symlink on a path or inside the folders copied. Copies to other places, such as agent definitions into
  `volley/.claude/agents/`, still prompt. Registered in the volley repo's `.claude/settings.json`, and no OpenCode
  twin. Tests: `hooks/tests/skill-mirror-approve.test.sh`.

## Keys in a session

Both are for `~/.claude/settings.json`, so they cover every repo and every minion. Neither has an OpenCode twin.
The marker below is the text that replaces a hidden key, written "key hidden" in square brackets.

- **secret-filter.py** (`PostToolUse` / `*`, patterns in `guardlib/secret_shapes.py`): replaces each key in any string of
  a tool's output with the marker, through `updatedToolOutput`, and keeps the output's shape. Output with no key
  gets no reply. It knows keys by prefix (Linear, Context7, GitHub, Anthropic, OpenAI, AWS, Slack, JWT), private key
  blocks, `Authorization` and `Bearer` values, and values assigned to a name ending in KEY, TOKEN, SECRET or PASSWORD.
  An assigned value counts only when it looks random, a quoted password excepted. An unquoted name or dotted path
  with digits in fewer than three places, such as `Vector2i`, reads as code. It fails closed: an error or a 5-second
  overrun replaces every string with a short message naming the error type, and unparsable input exits 2 with a warning.
  Not covered: a failed tool call (`PostToolUseFailure` cannot replace output), output that arrives as a
  notification (Monitor events, a finished background agent's report), `!` commands, `@` file mentions, Claude
  Code's notes on changed files, a key with no prefix printed alone, a value without digits, a value passed as
  `--api-key value`, and a private key read from its middle. A hook timeout shows the output raw. The transcript and
  telemetry keep the original. Tests: `hooks/tests/secret-filter.test.sh`.
- **secret-guard.py** (`PreToolUse` / `Bash|Monitor|Read|Edit|Write`, rules in `guardlib/secret_dumps.py`): refuses a
  command or Read that prints a file in `PROTECTED` whole, and refuses `env`, `printenv`, bare `set` and
  `export -p`. A pipe into something that narrows the text, a redirect to a file or a capture in a variable passes. A
  Read passes with a limit of 200 lines or fewer, or an offset past line 1. It also refuses an Edit, Write or Bash
  command that would leave more markers in a file than before, since that writes over a real key. It also refuses
  a `jq`, `grep`, `sed` or `awk` that prints a secret-named field of a listed file (`guardlib/secret_fields.py`),
  and an `echo` of such a variable after sourcing one. Capturing the value, or piping it to a command that prints
  no text, passes. A field is missed when its name is not in the command, as with a whole parent object. Not covered: a
  program that opens the file itself (`python3 -c`, `cp` then `cat`), `xargs`, `find -exec`, `$(<file)`, brace
  expansion, and the Grep tool. Fails open. Tests: `hooks/tests/secret-guard.test.sh`.

## Verified

Each script was pipe-tested standalone with synthetic stdin JSON matching the
Claude Code hook input schema (deny/block and allow cases for every branch);
see the session that authored this port for the exact invocations. All fired
correctly.

Note: testing in this environment's interactive shell surfaced a `grep` shell
function shim (from a Claude Code snapshot) that aliases `grep` to `ugrep` and
subtly changes `-q` behaviour against pattern literals like `$'\n'`. That
shim is a testing-environment artifact only, absent from the plain `bash`
process the hook runner spawns. The git-guards logic now lives in
`hooks/git-guards.py` and its classifier `hooks/command-rules.py`, which do
not shell out to `grep`.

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

- **injection-guard.py**: the exact `tool_response` shape for `WebSearch`/
  `WebFetch` was not confirmed against a live payload, so the scan walks every string leaf at any depth
  and does not depend on a key name. Confirm the real shape and pin it in the test fixtures.
