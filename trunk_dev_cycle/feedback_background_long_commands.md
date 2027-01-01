---
name: feedback_background_long_commands
description: "Before every Bash call I ask one question: is this a quick read? If it is not, the call goes out with `run_in_background: true`. Minions follow the same rule through the `commits` skill. I run terminal commands in the background by default, with `run_in_background: true` from the start. The foreground is only for quick reads whose output I need in the same step: git status/log/diff, grep, a small file read, a lint on a few files. Anything that runs the test suite (`./.ci/run_gut.sh`, ggut, a headless GUT probe), a Godot import or headless run, a commit (its lefthook pre-commit runs the suite), a push, or any network or API call (git fetch/pull, LFS pulls, every `gh` call, curl to Linear) goes in the background, along with CI watches and wait loops. I keep working or end the turn, and act on the completion notification. After every push to a PR branch I run `scripts/pr/watch-ci.sh` in the background straight away, with no lead-in sleep, and after the bot APPROVE I run `scripts/pr/watch-merge.sh` in the background, never a sleep loop. FIRES WHEN I am about to run any Bash command that is not a quick read, such as a layout capture (`capture.sh`) or a Godot import, or about to `sleep` before reading a background command's output."
metadata:
  node_type: memory
  parent: feedback_inflight
  type: feedback
---

I run terminal commands in the background by default, with `run_in_background: true` on the Bash call. Josh, 2026-12-13: "remember to run terminal commands in background".

**The check sits at the Bash call, not in my recall.** Before every Bash call I ask whether it is a quick read from the list below. If it is not, I set `run_in_background: true` on that call, whatever I expect it to take. On 2026-12-20 I ran `git commit`, `git push`, `gh pr create`, `gh workflow run`, `./.ci/run_gut.sh`, layout captures and curl to Linear in the foreground all session, with this rule written. Each one put a prompt in front of Josh. Josh, 2026-12-20: "you still run stuff in foreground and i get this prompt". On 2027-01-01 I ran two layout captures in the foreground with a 400-second timeout, one chained after a Godot import. The first hung for all 400 seconds while Josh's message waited. Josh: "background?"

**Minions run in the background too.** A minion runs its test runs, commits and pushes with `run_in_background: true`, and runs an `rm` of a scratch file as a separate Bash command ([[feedback_temporary_files_carry_zz]]). The `commits` skill, Running commands, carries both to every minion that commits.

The foreground is only for quick reads whose output I need in the same step:

- `git status`, `git log`, `git diff`.
- grep, and a read of a small file.
- A lint on a few files.

Everything else goes in the background, whatever its expected length:

- The test suite: `./.ci/run_gut.sh`, ggut, a headless GUT probe, and any command chained with them.
- A Godot import (`godot --headless --import`) or any headless game run: a layout capture, a Carnival playtest, or a playtest on Josh's go for that run ([[feedback_playtesting_is_joshs]]).
- `git commit`, since its lefthook pre-commit runs the full GUT suite.
- git over the network: `git push`, `git fetch`, `git pull`, and LFS pulls.
- Every `gh` call: `pr create`, `pr edit`, `pr view`, `pr checks`, `run`, `workflow run`, `api`.
- curl to the Linear API, such as the PR link after `gh pr create`.
- PR watches: `scripts/pr/watch-ci.sh` and `scripts/pr/watch-merge.sh`.
- `until` and `sleep` loops that wait on a condition.

The GUT suite takes about 5 seconds and I cap it with `timeout 15`, so a run that hits the cap is a hang I investigate, not a reason for a longer timeout (`commits` skill, ggut runtime expectations).

While a background command runs I keep working or end the turn, the same as during a minion dispatch ([[feedback_fill_dispatch_latency_with_small_work]]). I act on the completion notification and do not poll its output.

**I read a background result when its notification arrives.** After a background command, I keep working or end the turn, and I read its output only on the notification. On 2026-12-15 I backgrounded commands correctly, then ran `sleep 8; cat <output file>`, `sleep 15; ...` and `sleep 45; cat ...` in the foreground to read each result early, five times in one session. Each sleep held the turn exactly as a foreground command would. Josh moved the 45-second one to the background by hand. Josh, 2026-12-15: "why are you still sleeping, look at memory?" A `sleep` before reading a background result is the same failure as a sleep before a CI watch.

**Why:** 2026-12-06, Josh backgrounded my Bash calls by hand twice in one session: a `gh pr checks --watch` wait loop, and a commit chained with a headless game run, both sent foreground with long timeouts. Each one held the turn, and Josh could not reach me until he moved it. Josh: "memory background long running terminals automatically anything that involves long sleep". On 2026-12-09 I ran `git push` and `gh pr create` in the foreground, and one blocked long enough that Josh moved it to the background by hand. Josh: "remember to run all io / api commands in background". On 2026-12-10 Josh extended it to the tests. Josh: "test runner goes in background too". On 2026-12-13 the rule still drew its line at network and API commands, and I kept running other slow commands in the foreground. A `git commit`, whose pre-commit runs the full GUT suite, went out chained with `git push`, and Josh had to background it by hand. Repeated `./.ci/run_gut.sh` runs, `godot --headless --import` runs and headless GUT probes each held the turn for a minute or more. Josh widened the rule to every terminal command.

**After every push to a PR branch, I listen to CI for that push.** I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background, with the pushed commit's sha, straight after the push with no lead-in sleep of any length. It waits on GitHub's check-suite events, not a timer, and its notification lists each check's conclusion, the sha and the mergeable state. It exits 1 when a check failed, and 5 with a `conflicting:` line when the PR conflicts with main. I treat a conflict as a failure. Josh agreed to that on 2026-12-23, after I missed one on #1766 whose watch had finished as "completed".

Josh, 2026-12-09: "in the background when push you should listen to ci for that". The same day he corrected a bare `sleep 20` before the watch: "sleep 20 is a hack". On 2026-12-10 I twice prefixed it with `sleep 2;` "to let the push register", though it waits for that sha's runs itself. Josh: "why are we still sleeping?"

**After I fire the bot APPROVE, I listen for the merge.** I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-merge.sh <n>` in the background. It waits through the merge queue until the PR merges, closes or leaves the queue. On a merge it fast-forwards a clean main tree and removes the PR's clean worktree. It also deletes the branch's `build/layout-capture/<branch>` folder in both trees ([[reference_layout_capture_tool]]), and the local branch if its last commit is the one that merged and no worktree has it checked out. A branch it leaves alone is named in its output. It prints the Linear issue's state only when `LINEAR_API_KEY` is set. On its notification I read the linked Linear issue's state myself and confirm it moved (`pr` skill, Linking the PR to its Linear issue). On a dequeue, a close or a conflict (exit 5), I read why before I act. If it prints `watch failed:` (exit 3), then nothing is watching the PR, and I restart it with the `WATCH_SINCE` value it prints, which is UTC. A kick for failed checks dismisses the bot approval in the same turn ([[feedback_dismiss_approve_before_changing]]). Josh, 2026-12-09: "could you set merge queue background task same as ci?"

This is the shell-command side of [[feedback_background_subagents]]: whatever is not a quick read runs in the background, and I stay reachable.
