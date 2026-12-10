---
name: feedback_background_long_commands
description: "I run every shell command that waits on the network or an external API, and any command that waits or runs long, with `run_in_background: true` from the start: git push/fetch/pull, every `gh` call (pr create/edit/view/checks, run, workflow run, api), curl to the Linear API, LFS pulls, CI watches, until/sleep loops, a headless game run on Josh's go, the GUT runner (`./.ci/run_gut.sh`, ggut) and anything chained with it. Local quick reads (git status, grep, file reads) stay foreground. I keep working or end the turn, and act on the completion notification. After every push I run `scripts/pr/watch-ci.sh` in the background straight away, with no lead-in sleep, and after the bot APPROVE I run `scripts/pr/watch-merge.sh` in the background, never a sleep loop. FIRES WHEN I am about to run git push/fetch/pull, gh, curl or an LFS pull, run the GUT runner, set a long Bash timeout, or write a wait loop."
metadata:
  node_type: memory
  parent: feedback_inflight
  type: feedback
---

I run every command that waits on the network or an external API in the background, with `run_in_background: true` on the Bash call. Its length does not matter: a network wait can block for seconds or for minutes. That covers:

- git over the network: `git push`, `git fetch`, `git pull`, and LFS pulls.
- Every `gh` call: `pr create`, `pr edit`, `pr view`, `pr checks`, `run`, `workflow run`, `api`.
- curl to the Linear API, such as the PR link after `gh pr create`.

I run any other command that waits or runs long in the background too:

- PR watches: `scripts/pr/watch-ci.sh` and `scripts/pr/watch-merge.sh`.
- `until` and `sleep` loops that wait on a condition.
- A game run: a layout capture, or a playtest on Josh's go for that run ([[feedback_playtesting_is_joshs]]).
- The GUT runner (`./.ci/run_gut.sh`, ggut) and any command chained with it: a headless capture, an import, a commit.
- Any chain whose parts add up to a long wait.
- Anything I would give a timeout past a minute or two.

Local quick reads stay in the foreground: `git status`, `git log`, `git diff`, grep, file reads. The GUT suite finishes in seconds, so a run that goes past a few seconds is a hang I investigate, not a reason for a longer timeout (`commits` skill, ggut runtime expectations).

While a background command runs I keep working or end the turn, the same as during a minion dispatch ([[feedback_fill_dispatch_latency_with_small_work]]). I act on the completion notification and do not poll its output.

**Why:** 2026-12-06, Josh backgrounded my Bash calls by hand twice in one session: a `gh pr checks --watch` wait loop, and a commit chained with a headless game run, both sent foreground with long timeouts. Each one held the turn, and Josh could not reach me until he moved it. Josh: "memory background long running terminals automatically anything that involves long sleep". On 2026-12-09 I ran `git push` and `gh pr create` in the foreground, and one blocked long enough that Josh moved it to the background by hand. Josh: "remember to run all io / api commands in background". On 2026-12-10 Josh extended it to the tests. Josh: "test runner goes in background too".

**After every push, I listen to CI for that push.** I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background, with the pushed commit's sha, straight after the push with no lead-in sleep of any length. It waits on GitHub's check-suite events, not a timer, and its notification lists each check's conclusion, the sha and the mergeable state. It exits 1 when a check failed.

Josh, 2026-12-09: "in the background when push you should listen to ci for that". The same day he corrected a bare `sleep 20` before the watch: "sleep 20 is a hack". On 2026-12-10 I twice prefixed it with `sleep 2;` "to let the push register", though it waits for that sha's runs itself. Josh: "why are we still sleeping?"

**After I fire the bot APPROVE, I listen for the merge.** I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-merge.sh <n>` in the background. It waits through the merge queue until the PR merges, closes or leaves the queue. On a merge it fast-forwards a clean main tree and removes the PR's clean worktree. It also deletes the branch's `build/layout-capture/<branch>` folder in both trees ([[reference_layout_capture_tool]]). It prints the Linear issue's state only when `LINEAR_API_KEY` is set. On its notification I read the linked Linear issue's state myself and confirm it moved (`pr` skill, Linking the PR to its Linear issue). On a dequeue or a close, I read why before I act. Josh, 2026-12-09: "could you set merge queue background task same as ci?"

This is the shell-command side of [[feedback_background_subagents]]: whatever waits runs in the background, and I stay reachable.
