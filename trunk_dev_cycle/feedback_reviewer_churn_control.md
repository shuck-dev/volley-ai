---
metadata:
  node_type: memory
name: Review at author-signalled moments, scope-filter the diff
description: Match review weight to the change AND to the PR's history. Every diff pushed to an open PR gets a reviewer on the new range. On a long single-PR build, a doc-only or mechanical follow-up gets one, and the wider battle is for increments that change scope. The scope-filtered diff drives which reviewers run. FIRES WHEN about to dispatch reviewers on an increment of a PR already reviewed, or stacking review rounds within one big PR.
parent: feedback_re_battle
type: feedback
originSessionId: 60225dfd-277e-4c4b-8ef4-5843bb535764
---
metadata:
Reviewer dispatch happens when the challenge first opens and after every diff pushed to it while it is open. Each diff sends a reviewer over the new range alone, and that range decides how many go out ([[feedback_re_fan_only_on_scope_change]]).

## Recognise churn on a long single-PR build

A big PR built across many turns is ONE review surface, not a series of independent PRs each owed its own battle. The core got a full multi-lens review; later increments do not each re-earn the whole machinery. Before dispatching reviewers on an increment, ask: does this change carry real risk the existing review did not cover? A doc-only rework, a rename, a mechanical follow-up, a 2dp clamp or a comment fix gets one path-matched reviewer on the new range. Reserve a wider battle for increments with genuine defect surface (new logic, signal/lifecycle change, save-format touch, a behaviour the prior review never saw). Josh 2026-06-02, after I ran five reviewers on the spine, three re-reviewers, a tiebreaker, test-coverage on the strip, and was about to fire two more on a doc rework of the same PR: "no review you should recognise churn, as this is a big one." I had read that as no reviewer at all for a low-risk increment. Josh's 2026-12-23 words replace that reading: "alway send review on diff, small just means minion will be quick". The churn to avoid is the stack of reviewers. Related: [[feedback_dispatcher_focus_low_wip]].

After a push, the organiser computes `git diff <last-reviewed-sha>..<current-head>` and maps the changed files to reviewer scopes (each agent's `description` declares its scope). Only reviewers whose scope was touched re-run. A push that only touches tests skips `code-quality`, `architecture` and `gdscript-conventions` for the .gd production surface; only `test-coverage` runs.

**Why:** before this rule, every push re-dispatched every reviewer against the full challenge diff. On a three-commit revision cycle addressing a single comment, four reviewers re-read the whole rack_display.gd four times and produced four redundant approvals. The labels churned and Josh's inbox bloated. Rule given by Josh 2026-04-23.

**How to apply (organiser):**

1. On a diff pushed to an open PR, let the strip happen and dispatch in the same turn. If the PR has merged, send no review.
2. Hydrate challenge state and read the last-reviewed SHA (from the last reviewer brief or the bot review).
3. Diff `last-reviewed..HEAD`. Partition the changed file set by reviewer scope:
   - `.gd` under `scripts/` → code-quality, architecture, gdscript-conventions
   - `.gd` under `tests/` → test-coverage
   - `.tscn` / `.tres` → godot-scene
   - `project.godot`, `**/*.import`, `export_presets.cfg` → asset-pipeline
   - `.github/**` → ci-and-workflows
   - `.md` → docs-and-writing
   - Player-facing strings (`description`, `display_name` in item, upgrade and partner `.tres`; `text =` labels in `.tscn`; UI-script literals) → copy-reviewer
   - Persisted player data (`scripts/progression/**`, a resource `key` saves reference, `config/name` or the `user://` save path, `scripts/core/settings.gd`) → save-format-warden
   - New deps (workflow `uses:`, `requirements-dev.txt`, `addons/**`, `.mcp.json`) → supply-chain-scout
   - Signals, tree lifecycle or input order (`connect(`, `emit(`, `tree_exit`, new autoloads) → signals-lifecycle, a secondary reviewer beside code-quality, never in its place
4. Dispatch only the touched reviewers, and just the one best path-matched reviewer when the diff is small and leaves the scope alone. Each prompt includes the SHA range and their scope-filter so their review is incremental, not full-diff.
5. If a reviewer's scope-filtered diff is empty, they approve immediately with "no changes in my scope since X".
