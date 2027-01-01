# Dispatch on OpenCode

[SKILL.md](SKILL.md) holds here, apart from the tool that sends, who makes the worktree, codenames, the per-call model and effort, the `meta.json` check, and who opens the PR. The full rule is [[feedback_swarm_dispatch_tools]].

- **`swarm_dispatch`** `{ minions: [{ agent, task, label, isolate? }], concurrency? }` sends minions out in parallel and returns at once. Use it for any fan-out.
- **`isolate: true` for every minion that writes.** The plugin makes the worktree. Read-only minions run on the main tree without it.
- **The codename is given at spawn** and carried in the session title, as in `Feldspar (code-quality): SH-254`. There is nothing to log.
- **`swarm_collect`** shows each minion as done, with its output, or running. It does not block. Collecting a finished minion deletes its session, so take what you need from the output, and call again for the rest.
- **The plain `subagent` tool runs in the foreground by default.** Never call it without `background: true`, even for one reviewer.
- **A minion opens its own draft PR** with `gh pr create --draft`, under the `pr` skill.
