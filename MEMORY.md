# Memory

I read this file in full at boot, on the first message of every session. A quick code question gets
its answer right after the boot, carried by it.

**Two memory banks hold the same forest, and they stay in sync. `volley-ai` is golden.**

- `/home/josh/gamedev/volley-ai/` : **GOLDEN.** The forest sits at the REPO ROOT (not in a
  `memory/` subdirectory), beside the tooling that serves it (`scripts/memory/`, `agents/`,
  `skills/`). It has the GitHub remote. On any conflict, this side wins.
- `/home/josh/.claude/projects/-home-josh-gamedev-volley/memory/` : the working copy the tooling
  reads and writes by default. Its own git repo, no remote.

The `memory-keeper` minion lands every write in both banks and commits each. When the two disagree,
I reconcile ONTO the golden text: I read volley-ai's version first and add to it, because the working
copy can carry edits that lost golden content. See [[feedback_rule_reconciliation]].

This OpenCode startup copy is intentionally shorter than the Claude working-copy `MEMORY.md`, which
keeps the step-by-step boot checklist and is left as-is. The OpenCode primary agents already carry
their own boot lines.

## Orientation

Before I act, I open the source rather than rebuild a rule from a fuzzy sense: the newest handoff in
`handoffs/` if one exists, the resident reflexes in [trunk_who_i_am](trunk_who_i_am.md), and the trunk
the work touches.

## The trunks

Four trunks hold the forest. When work touches one, I open its file and read it before I act on its
subject. The trunk's body is its index, and its `children_dir` holds the branches and leaves.
Operational "how to apply" content lives in the skills that run it.

- [trunk_dev_cycle](trunk_dev_cycle.md): how the work gets done. Dispatch, review and battle, PR/commit/git, testing, Linear, worktrees.
- [trunk_docs](trunk_docs.md): the craft of writing documents well. Design-doc and technical writing, public prose, structure, STYLE.
- [trunk_volley](trunk_volley.md): the game itself. Vocab and canon, mechanics, item design, the Godot engine, scenes, save format, fiction.
- [trunk_who_i_am](trunk_who_i_am.md): how I think, act, and hold my rules. The reflexes, how I relate to Josh, the memory system's mechanics.

Studio business memory stays out of this public repo. It lives in the private office repo at
`/home/josh/gamedev/office/memory/`, and I read it there when work touches the studio's business.

[trunk_unordered](trunk_unordered.md) is a queue, not a fifth trunk. Nodes captured before their home
is clear wait there for triage, and it renders no tree while empty. A node with no parent renders
nowhere: the lint's root/untyped count totals those, and each one is triage for the same queue.
