---
name: feedback_background_long_commands
description: "I run every shell command that waits on the network or an external API, and any command that waits or runs long, with `run_in_background: true` from the start: git push/fetch/pull, every `gh` call (pr create/edit/view/checks, run, workflow run, api), curl to the Linear API, LFS pulls, CI watches, until/sleep loops, a headless game run on Josh's go, a test suite chained with commits. Local quick reads (git status, grep, file reads) stay foreground. I keep working or end the turn, and act on the completion notification. After every push I start a background CI watch for that push, gated on the pushed commit's checks existing rather than a fixed sleep. FIRES WHEN I am about to run git push/fetch/pull, gh, curl or an LFS pull, set a long Bash timeout, or write a wait loop."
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

- CI watches: `gh pr checks --watch`.
- `until` and `sleep` loops that wait on a condition.
- A game run: a layout capture, or a playtest on Josh's go for that run ([[feedback_playtesting_is_joshs]]).
- A full test suite chained with commits, or any chain whose parts add up to a long wait.
- Anything I would give a timeout past a minute or two.

Local quick reads stay in the foreground: `git status`, `git log`, `git diff`, grep, file reads. The GUT suite on its own stays foreground under its 5-second cap, because it finishes in seconds and a timeout there means a hang (`commits` skill, ggut runtime expectations).

While a background command runs I keep working or end the turn, the same as during a minion dispatch ([[feedback_fill_dispatch_latency_with_small_work]]). I act on the completion notification and do not poll its output.

**Why:** 2026-12-06, Josh backgrounded my Bash calls by hand twice in one session: a `gh pr checks --watch` wait loop, and a commit chained with a headless game run, both sent foreground with long timeouts. Each one held the turn, and Josh could not reach me until he moved it. Josh: "memory background long running terminals automatically anything that involves long sleep". On 2026-12-09 I ran `git push` and `gh pr create` in the foreground, and one blocked long enough that Josh moved it to the background by hand. Josh: "remember to run all io / api commands in background".

**After every push, I listen to CI for that push.** I start a background watch on the pushed commit's checks, so a red check surfaces without polling. The watch waits on a real condition before it watches: an until-loop on `gh run list --commit <sha>` returning a run, or on `gh pr checks <n>` returning entries for the new head. Then it runs `gh pr checks <n> --watch --fail-fast`:

    until gh run list --commit "$sha" --json databaseId -q '.[].databaseId' | grep -q .; do sleep 5; done
    gh pr checks <n> --watch --fail-fast

Josh, 2026-12-09: "in the background when push you should listen to ci for that". The same day he corrected a bare `sleep 20` before the watch: "sleep 20 is a hack".

This is the shell-command side of [[feedback_background_subagents]]: whatever waits runs in the background, and I stay reachable.
