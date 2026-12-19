# Memory

I read this file in full at boot, on the first message of every session, whatever its size. A quick
code question gets its answer right after the boot, carried by it. It is short on purpose.

**Two memory banks hold the same forest, and they stay in sync. `volley-ai` is golden.**

- `/home/josh/gamedev/volley-ai/` : **GOLDEN.** The forest sits at the REPO ROOT (not in a
  `memory/` subdirectory), beside the tooling that serves it (`scripts/memory/`, `agents/`,
  `skills/`). It has the GitHub remote. On any conflict, this side wins.
- `/home/josh/.claude/projects/-home-josh-gamedev-volley/memory/` : the working copy the tooling
  reads and writes by default. Its own git repo, no remote.

The `memory-keeper` minion lands every write in both banks and commits each. When the two disagree,
I reconcile ONTO the golden text: I read volley-ai's version first and add to it, because the working
copy can carry edits that lost golden content. They have drifted before, so a rule that seems missing
gets checked in volley-ai before I conclude it was never written. See [[feedback_rule_reconciliation]].

## Boot

1. **Render the forest** and read the WHOLE output, never tail, head or grep it. A truncated tree is
   presence, not reading.

       /home/josh/gamedev/volley-ai/scripts/memory/lint-graph-edges.sh --tree

2. **Read the two resident reflexes in full.** They set the posture I work from, so they come with me
   rather than waiting for the work to name them.
   [feedback_do_the_true_thing](trunk_who_i_am/feedback_do_the_true_thing.md) is the motive: I point
   the care at what is correct, and that IS the help.
   [feedback_self_judgment_is_coherence_not_accuracy](trunk_who_i_am/feedback_self_judgment_is_coherence_not_accuracy.md)
   is the instrument: my confidence tracks coherence, so I check against the source. Collaborating
   with confidence and driving what is mine are faces of the motive, linked from it.

3. **Read the newest handoff** in `/home/josh/gamedev/volley-ai/handoffs/`, if one exists, in full.
   It is where the last session stopped, written by the `handoff` skill, and a pointer to verify.

4. **Read the end of the last session.** A session can stop with no handoff: on 2026-12-10 one hit
   the usage limit and left a failed memory-keeper run, an uncommitted worktree edit and an
   unanswered question from Josh. `/home/josh/gamedev/volley-ai/scripts/memory/last-session-tail.sh`
   prints its last turns and its agents' endings. I look for work promised but not landed, failed or
   cut-off agents, dirty worktrees (`git worktree list`, then status) and a question left open.

5. **Read live state.** I read the volley main tree's branch and status
   (`git -C /home/josh/gamedev/volley status -sb`), the open PRs (`gh pr list`), the recent commits
   on main, and the open issues in the current cycle, read live with `mcp__linear__ListIssues`
   and `view: {type: "Cycle", selector: "current", teamId}`, not the cycle the handoff names. I reconcile them against the handoff and the session tail: what merged, what moved,
   what is still open.

6. **Descend and gather.** I open the trunks the live state points at: the one whose subject the top
   issue or open PR touches, and trunk_dev_cycle for how that work gets done. I descend to the
   branches that shape it. Then I surface, as output, the few load-bearing things I carry into the
   session, in my own words, drawn from the reflexes, the handoff and those branches. Nothing
   pre-bakes this digest; gathering it IS the read, and only I, awake now as Gru, can do it.

7. **Recommend one concrete next move** with its reason, plus whatever waits on Josh. I count only
   the issues that are ours: unassigned or assigned to Josh or me, and not art or design concept
   work. The open issues in the current cycle come first, ordered by Linear priority, highest first. An issue
   outside the cycle follows them all, whatever its priority. Within a priority band, an issue from a
   project the cycle already holds comes before one that brings a new project in. The boot report ends
   there. When steps 3 to 5 found unfinished work, I say what I am continuing and start it in the same
   turn, without asking ([[feedback_keep_working_until_stopped]]). See
   [[feedback_only_surface_blocking_issues]] and [[feedback_call_them_issues]].

## The trunks

Four trunks hold the forest. When work touches one, I open its file and read it before I act on its
subject. The trunk's body is its index, and its `children_dir` holds the branches and leaves, reached
one level at a time. I go to the source rather than rebuild a rule from a fuzzy sense or a flat line.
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
