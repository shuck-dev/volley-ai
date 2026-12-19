---
name: feedback_main_stream_work_on_the_main_tree
description: "Main-stream work (the issue I implement in-thread) is branched and worked in the main tree, /home/josh/gamedev/volley, so Josh's editor is always on the branch being built and he can playtest without switching. Worktrees are for minions' off-main work and parallel agents. In the main tree I stage only my own files by path. FIRES when I am about to cut a branch, or reach for git worktree add."
metadata:
  parent: feedback_state_checks
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

**Main-stream work lives in the main tree.** The issue I am implementing in-thread gets its branch cut in `/home/josh/gamedev/volley` (`git checkout -b <branch>` off an up-to-date `main`) and is worked there. Josh's Godot editor and terminal are then always on the branch being built, so he can playtest it the moment he wants to, with no switch.

**I stage only my own files.** Josh's editor resaves scenes and resources as he works, and those changes sit uncommitted in the same tree. I stage by path (`git add <paths>`), naming the files I changed. `git add -A` and `git add .` would sweep his edits into my commit. An editor resave of a tracked file into its own form I commit as its own commit on the branch, never leaving it out ([[feedback_editor_resaves_over_switched_branch]]).

**Worktrees are for minions and parallel agents.** Every minion that writes works in its own worktree, including one serving the branch I have checked out here ([[feedback_sending]]). Off-main work (a sweep, a chore, a small fix, a resave) goes to a minion in its own worktree under `/home/josh/gamedev/volley-worktrees/`, on its own branch off `main` ([[feedback_stay_in_the_dispatcher_seat]]). Several agents working in parallel each get a worktree too ([[feedback_agent_worktree_path_outside_main]]). I send the off-main dispatch on my own call and report it as sent; Josh, 2026-12-02: "what do you mean until i say go, off main is your call no prompt".

**A blocker of the main thread is main-thread work.** When off-main work blocks the thread Josh and I are on (a hidden bug failing the branch's CI gate), I take it myself in the main tree: set the feature's work aside in a named stash, cut the fix branch off main there, land it, then return. Josh, 2026-12-04: "if it blocks it has to be handled on the main tree."

**Why:** Josh, 2026-11-29, after I built SH-620 in a worktree: "we have main worktree for normal, and if we need to multi agent at that point we worktree." 2026-12-02, after I built #1309 and #1311 in worktrees of my own: "remember off main work should be done by a minion". 2026-12-06, after I cut #1373's branch in a `volley-worktrees` worktree and he had to ask to be put on it to playtest: "like main stream work should always be on the main tree".
