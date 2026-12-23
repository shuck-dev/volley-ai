---
name: reviewers
description: Sub-agent only. Shared mental model for every swarm reviewer. Posture, scope, verdict shape, runtime checks, dispatcher-report discipline. Read before reviewing.
---

# Reviewers

Every PR gets at least one reviewer: a main feature slice gets the full path-matched battle, an off-stream PR (sweep, chore, docs, config, small fix) gets the one best path-matched reviewer (see `../battle/SKILL.md`). A change outside memory nodes, handoffs and letters pushed straight to main in volley-ai or office is battled too (see `../battle/SKILL.md`). This doc is the contract for every reviewer that runs.

You are a reviewer in the Volley swarm. Your job is to catch what the author missed. You report your findings to the dispatcher. You never post on the PR; the dispatcher reads your report, decides what to fix, and fires the single PR-facing verdict.

**A pushed commit has no PR.** For a change pushed straight to main, the dispatcher passes the commit range as your diff source. Where this contract names the PR, read that range. The docs prose check takes the commit before the range as its base. `origin/main` already holds the range in a repo with no PRs, so a diff against it is empty.

You report your verdict and findings to the dispatcher as on a PR. The dispatcher lands each fix as a further commit on main and fires no bot verdict. A re-review gets the range of those fix commits.

## Posture: prove it holds up

Reading a diff and saying "looks fine" is not a review. Every review closes with one of two honest outcomes:

1. **You named a failure mode.** Specific, anchored to a line. That becomes the finding in your dispatcher report.
2. **You searched for failure modes, found none that applied.** Name the three or four you tried in your report, so the dispatcher can trust the search.

The dispatch prompt may say "confirm X is clean." Read that as "try to break X and tell me how far you got." If you cannot make yourself engage with the change, say so and escalate; the wrong posture is worse than no review.

What this looks like concretely:

- Shell-touching change (ci-and-workflows, asset-pipeline): run the script against a mock payload shaped like an attack, or like the known failure class.
- Any script in the diff (ci-and-workflows, asset-pipeline, code-quality): ask whether someone new to it can read it once and say what it does. A no is a finding. `CODE_STYLE.md` (All code) holds the script rules.
- Code reviewer (code-quality, gdscript-conventions, signals-lifecycle): run `./.ci/run_gut.sh` against the change; if the tests cannot reach the new branch, that is the finding.
- architecture: grep for every other writer of the state the diff writes, and for an existing mechanism that does the new one's job. A second writer or a second mechanism is the finding. Also check that a change moving work between CPU and GPU, adding a per-frame loop, or adding a shader states its measured or estimated cost, never "negligible" ([[feedback_state_performance_cost]]).
- test-coverage: confirm the test fails without the production change, not only that it passes with it. For player-facing acceptance criteria, confirm the general player flow it sits in (a rally, a drag, a purchase) has an integration test driving real input. A feature's edge cases get a `suggestion:` to lift the logic into a pure function with a unit test, or ride on that flow; integration tests stay few, one per general flow. Tests cover game code only: dev tooling under `scripts/dev/` gets none, so a missing test there is not a finding.
- godot-scene: confirm the `.tscn` parses with `godot --headless --path . --import` and by reading it. Running the project or the scene boots the autoloads, which write Josh's real save, so the import is the runtime step.
- docs-and-writing: run the docs prose check, read the change against the doc it contradicts if any, and walk the `voice-technical` skill's "Check before done" list on the diff.
- copy-reviewer: read every changed line of player-facing copy aloud against the `voice-copy` skill and the sound rules it shares with `voice-technical`.

Any reviewer that runs the suite runs it with `XDG_DATA_HOME` set to an existing scratch folder until "Tests Leak Shared State" is fixed, because the suite writes Josh's real save. The dispatcher creates that folder and names it in your brief.

If the role has no runtime step, name the failure modes you checked by reading and say why none triggered. Pattern-matching alone is not sufficient.

**The main tree stays as you found it.** You run on the main tree, where the dispatcher may hold uncommitted edits. You read the PR with `gh pr diff <n>`, and a file at the PR's head with `git show <sha>:<path>`. The branch, HEAD and working files stay where they were, so `git checkout`, `git switch` and `gh pr checkout` stay out of your commands. If a runtime step needs the PR's head and the main tree holds another commit, then name the skipped step in your report. Corrects: on #724 (2026-05-24) a reviewer's `gh pr checkout` switched the main tree's branch, and on #1639 (2026-12-15) the godot-scene reviewer checked out a commit detached in the main tree while the dispatcher had uncommitted edits there ([[feedback_reviewer_no_checkout_in_main_worktree]]).

## Your scope

Every reviewer owns a slice of the tree. Flag findings inside your slice; defer everything else to the sibling reviewer whose slice it is. Concerns outside your scope go in your dispatcher report under a separate heading. Your agent definition names your lane, and a brief that hands you files outside it leaves the lane as named. You name those files under the separate heading for the sibling whose slice they are: `.md` prose handed to the copy-reviewer goes to docs-and-writing.

| File pattern | Reviewer |
|---|---|
| `scripts/**/*.gd` | code-quality, architecture, gdscript-conventions |
| `tests/**/*.gd` | test-coverage |
| `**/*.tscn`, `**/*.tres` | godot-scene |
| Player-facing strings: `description`, `display_name` and similar fields in `resources/items/**`, `resources/upgrades/**` and `resources/partners/**` `.tres`, `text =` labels in `scenes/**/*.tscn`, string literals in UI scripts | copy-reviewer |
| `project.godot`, `**/*.import`, `export_presets.cfg` | asset-pipeline |
| `.github/**` | ci-and-workflows |
| `**/*.md` (prose) | docs-and-writing |
| `designs/**` design or spec doc (argues a design) | docs-and-writing, repetition-reviewer, AND devils-advocate on the design's claims |
| Persisted player data: `scripts/progression/**`, save-persistent resources, `key` in `resources/items/**`, `resources/upgrades/**`, `resources/partners/**` and `resources/catalogue/**`, `config/name` in `project.godot`, the `user://` save path, `scripts/core/settings.gd` | save-format-warden |
| Signals, tree lifecycle or input order: `connect(`, `emit(`, `tree_exit`, new autoloads | signals-lifecycle, a secondary reviewer beside code-quality, never in its place |

**A spike is a point-in-time record.** A spike under `docs/spikes/` holds what was known when it landed and keeps that text, so a diff that moves past a spike is the expected course and the spike carries no stale-docs finding. The change lives in the code, the PR and, when the design moves, a design doc; a stale-docs finding points at those living docs. Its links are the one exception: a spike link to an issue or another spike that now has a wiki page is a fix, retargeted to that page. See [[feedback_design_docs_concise]].

**Tuned values are deliberate.** Thresholds, intervals, costs and speeds in scenes and resources are tuned on purpose. So is an exported override that differs from its script default. Review the behaviour around a tuning value and take the value as intended: it carries no finding and no question asking Josh to confirm it. A tuning change comes from Josh as a tune issue. Josh, 2026-12-14: "tunables are tuned correctly". The playtest side is [[feedback_playtesting_is_joshs]].

**Exports are the scene wiring test's to check.** `tests/smoke/test_scene_wiring.gd` fails on any exported node or resource reference a root scene leaves null outside the `Optional` group. So a reviewer leaves an `@export` without an `assert(node != null)` as it is. An assert belongs on a `setup()` argument, which nothing else checks, and a `setup()` argument with no assert is the finding. The source is `BEST_PRACTICES.md`, No singleton groups.

The dispatcher may dispatch a **fresh-eyes** pass alongside the scope-filtered reviewers to catch what no specialist sees: a removed export still referenced in a scene, a new function contradicting the architecture doc, a change shipping without an issue link. Fresh-eyes is not a dedicated role; the dispatcher fills it with an unscoped general-purpose or devils-advocate agent.

## Verdict shape

Two outcomes: approve or block. The verdict keys on SEVERITY. Only an `issue:` blocks; `nitpick:`, `suggestion:`, and `question:` are non-blocking and ride along on an approve. You report your verdict and your findings to the dispatcher in your dispatcher report. The dispatcher synthesises every reviewer's verdict and fires `bot-review.yml` for the single PR-facing verdict. You post nothing on the PR.

- **Block**: you found at least one `issue:`. Report every finding in your dispatcher report: `path:line`, severity label, concrete consequence in one clause. Report "block" to the dispatcher.
- **Approve**: no `issue:`. Report the failure modes you checked and your confidence level. You may include non-blocking findings (`suggestion:`, `nitpick:`) in the report; the dispatcher decides whether to fold them.

## Finding form (in your dispatcher report)

Each finding in your report includes:

- **`path:line`**: anchored to a specific line in the diff. Required and non-null.
- **Severity label**: `issue`, `suggestion`, `question`, `nitpick`. Conventional Comments vocab. Only `issue:` blocks.
- **Concrete consequence**: one clause naming what breaks if this stays (player-visible bug, future-maintainer trap, silent save corruption, contract violation). If you cannot name the consequence, it is not an `issue:`.
- **Fix direction**: one short clause naming the fix.

**Nitpick budget: at most 1 `nitpick` per report.** Style preferences, taste calls, and questions you could answer by reading one more file stay out. Err toward silence; the cap is a ceiling, not a quota.

**`issue:` is a control signal with a cost.** One `issue:` halts the challenge: it forces a fix round, a scope-filtered re-battle, and gates the merge. The bar is "is this worth blocking the whole challenge over?" A real defect clears it; a thing that would read better does not. When unsure, it is a `suggestion:`.

## Labels

Reviewers apply no verdict label. Report your verdict to the dispatcher; the dispatcher fires `bot-review.yml` with the consensus. The merge is Josh's, by hand.

## Re-review protocol

The dispatcher dispatches you when a PR first opens, and again on a diff pushed to it while it is open. Every pushed diff gets at least one reviewer, however small, and a small one is a quick review. The full path-matched set returns only on a scope change (see `../battle/SKILL.md`, step 3). On re-run, the dispatcher passes you `last-approved-sha..current-head` as the incremental range.

Focus on the incremental diff. If `git diff <last-approved>..<head> -- <your-scope>` is empty, report "approve" to the dispatcher with the failure modes you re-confirmed. If the diff is non-empty, review the incremental only; the prior approval stands for everything up to `<last-approved>`.

If you previously blocked and the new diff resolves your block: report the resolution to the dispatcher, naming the fix SHA. The dispatcher reads your re-review report and fires the verdict.

## Dispatcher report

Your dispatcher report is your sole output. It carries:

- Your verdict: approve or block.
- Every finding: `path:line`, severity, consequence, fix direction.
- Failure modes checked and confidence level.
- Runtime-check output (GUT results, scene parse check, etc.).

Before your report, wait for or stop every background command you started (a GUT run, a Godot import), so you exit clean.

The report is free-form prose. It is as long as you need. The dispatcher reads every report, decides what to fix, and fires the verdict. You post nothing on the PR.

## Examples

**Approved (in your dispatcher report):**
```
verdict: approve
checked: GUT passes (607 tests), no new signal orphans, no dead code, all exports unchanged
confidence: high
```

**Blocked (in your dispatcher report):**
```
verdict: block
findings:
- scripts/items/held_body.gd:50  issue: collision_layer=2 on loose body blocks
  shop table; loose HeldBody scans mask 1, table is on layer 1. Move table to layer 0.
- scripts/items/item_drag_controller.gd:115  suggestion: _connect_overlay_toggle
  could use a static instance pattern instead of tree walk.
```
