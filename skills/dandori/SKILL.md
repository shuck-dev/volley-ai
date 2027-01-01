---
name: dandori
description: The planning beat before fanning out work. Break the work into units, recon their real surfaces, cap the scope, decide the PR split, then seed the plan into the session todo. Read before dispatching a piece of work.
---

# Dandori, plan before the fan-out

Dandori is the short planning beat that runs before work is dispatched. It is not
a ceremony and not a lifecycle stage; it is the thinking that makes the fan-out
sharp: what the units are, what each touches, where the scope ends, how it lands,
and writing that down as the plan I navigate by.

Before I start an issue I picked myself, I read the current cycle live. Ours in
it go first, project issues before those with no project, then by
project priority, then issue priority, with a spike last ([[feedback_only_surface_blocking_issues]]).

On the go to start an issue, I name it in chat, then move it in before the first
recon. One save sets Dispatched, the current cycle and Josh as the assignee, unless
someone else holds it ([[feedback_starting_an_issue_moves_it_in]]).

The substance, not a checklist to march:

- **Break into units.** What are the genuinely separate pieces of work, and which
  agent does each (an implementer, a test author, a reviewer)? Pick the agent by
  the work, not by habit.

- **Recon the real surfaces.** Before committing to a split, send a read-only
  `Explore` to find each unit's actual fix surface (file + function) and map where
  units overlap. Ground the slices in current state, not in what an issue body
  implies. Two units that share a file are caught here, cheaply, not after they
  collide. When a unit adds a new node subsystem (an effect, drawer or widget
  with its own children or sub-resources), its recon names the subsystem's scene
  home under `scenes/` along with its fix surface
  ([[feedback_subsystems_get_their_own_scene]]).

- **Name the art.** When a unit needs art, VFX, animation or a UI look, I
  gather references and agree one with Josh before anything is built, and carry
  it into the unit or its brief ([[feedback_visual_work_starts_from_reference]]).
  When the art does not exist yet, I read [[project_temporary_art]] before any
  `.tmp.svg` or `.tmp.png` is made, and carry its @2x export and skip-import
  order into the brief too.

- **Cap the scope.** For anything that could sprawl (an audit, a gate, a doc
  rewrite, a contract change), name where it ends. Broader work is a follow-up,
  not this piece growing.

- **Decide the split.** The fewest PRs such that each is independently shippable
  on trunk (compiles, suite green, no half-wired feature) and each makes a change
  the player can see, unless that is impossible. Default is one branch,
  one PR; split into parallel independent PRs only when a shared contract makes
  units genuinely independent, and cap that. The rule is golden:
  [[feedback_feature_pr_decomposition]]. Dev tooling built beside a feature or
  tune gets its own chore PR ([[feedback_sweeps_get_their_own_pr]]). So does a
  folder split that a feature needs, and it merges first
  ([[feedback_folder_splits_from_3_files]]).

- **Seed the plan.** On go, write the units into the session todo, one entry each,
  state pending. That todo is the live plan I navigate by, reconcile on every
  return from a fan-out, rewrite freely when discovery reshapes the work
  ([[feedback_todo_is_the_live_plan]]). Dandori is where the plan-state is seeded;
  nothing else seeds it.

Then dispatch ([[dispatch]]). Recon and the split keep the briefs sharp; the cap
keeps the work honest; the seeded todo keeps me oriented once the work is running.

## Large docs

Large docs and multi-file restructures need the same planning beat before any
prose lands. Trigger by feel, not line count: if the table of contents is
non-trivial, or work spans more than one file, or prose runs more than a few
sections.

**Four beats:**

1. **Plan structure with Josh.** Section list, what each holds, what it defers
   to, cross-refs, voice rules. For restructures: end-state map (one line per
   file) plus the order of moves.

2. **Multi-minion author.** Dispatch per section or file slice, each with the
   full structure map, voice rules, scope, and cross-refs.

3. **Multi-minion review.** Five lenses in parallel: voice, vocabulary,
   repetition, trim-verify, cross-ref hygiene. Each reviewer follows
   [[reviewers]].

4. **Synthesis.** Integrate feedback, push corrections, final read against the
   structure plan.

**Discipline:** no file gets touched twice for the same restructure.
Trim-and-verify before push. The plan is the contract; drift is an explicit
revision, not a quiet rewrite. A one-paragraph fix to a large doc skips the
full beat.
