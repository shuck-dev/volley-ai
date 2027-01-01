---
name: feedback_when_work_earns_an_issue
description: "The decision whether I propose a Linear issue. Josh's request or yes files the issue whatever the tables say, and after his yes I save without asking again. An issue holds work that waits. Work done now, inside or beside the current work, gets none. An issue: a feature, tune or design work planned for later, a bug Josh reports that the current branch did not cause, a spike or concept, a follow-up I will not do now. No issue: a bug found while working an issue, a prefactor, a sweep, refactor-as-you-go cleanup, a follow-on Josh asks to land next, a chore that is not a sweep, an off-main fix to tooling or CI, a volley-ai or office change. FIRES when I think 'this needs an issue', reach for CreateIssue or save_issue without an id, or claim a chore or sweep."
metadata:
  parent: feedback_filing_an_issue
  node_type: memory
  type: feedback
---

**An issue holds work that waits. Work I do now, inside or beside the current work, gets none.** Before I draft an issue, I ask whether the work waits for a later cycle. Work that lands now rides in the PR or branch it belongs to. Josh confirmed this ruleset on 2026-12-17.

**Josh's say-so files the issue, whatever the tables say.** The tables decide only whether I propose an issue. When Josh asks for one or says yes to my draft, I save it, even for work I do now. The text is shown in chat before the save either way, and when he asked for it but I had to guess any of its intent, I wait for his yes ([[feedback_ask_before_saving_an_issue]]). After his yes I save without asking again. Josh, 2026-12-22: "can do issue if i say so hook too strict". Corrects: on 2026-12-22 Josh said "lets do autoplay button", I drafted an issue, and he said "y". The `CreateIssue` hook then sent me to read this node. I read "work done now gets none" and stalled to ask him again.

**Work that waits gets an issue.**

| Work | How I file it | Cycle |
|---|---|---|
| A feature, tune or design work planned for later | I show the draft and save it after Josh's yes ([[feedback_ask_before_saving_an_issue]]). | The next cycle with room |
| A bug Josh reports that the current branch did not cause | I show the draft and save it after Josh's yes, and tracing goes to a minion ([[feedback_file_reported_bugs_first]]). | The current cycle if it breaks play, else the next |
| A spike or concept | I show the draft and save it after Josh's yes. | One cycle further out |
| A follow-up found during work that I will not do now | I show the draft and save it after Josh's yes. | The next cycle |

Capacity and roll-forward live in [[feedback_new_issues_skip_the_current_cycle]].

**Work done now gets no issue.**

| Work | Where it lands |
|---|---|
| A bug found while working an issue | That issue's PR, as a separate commit ([[feedback_refactor_as_you_go]]) |
| A prefactor | An acceptance criterion on the issue it enables ([[feedback_prefactors_ride_in_the_enabled_issue]]) |
| A sweep, one rule applied across files | A `chore/<slug>` branch off main and an unlinked PR ([[feedback_sweeps_get_their_own_pr]]) |
| Dev tooling built beside a feature or tune, such as a dev overlay | A `chore/<slug>` branch off main and its own PR ([[feedback_sweeps_get_their_own_pr]]) |
| A folder split that a feature needs | A `chore/<slug>` branch off main and its own PR, merged before the feature ([[feedback_folder_splits_from_3_files]]) |
| Refactor-as-you-go cleanup | The PR already touching the file ([[feedback_refactor_as_you_go]]) |
| A follow-on Josh asks for mid-session to land next | The next PR. The miss ease went straight to #1647 when Josh said "next pr". |
| A chore that is not a sweep (dependency bumps, config) | Usually an automated PR |
| An off-main fix to tooling or CI, such as the PR asset preview | A PR straight from main |
| A volley-ai or office change (memory, skills, hooks) | Straight to main ([[feedback_ai_repo_commits_to_main]]) |

Josh, 2026-12-17, on the follow-on: "1 no issue". On a chore that is not a sweep: "2 usually auto prd". On 2026-12-19 I filed SH-798 for the PR's audio preview links downloading instead of playing. Josh: "we dont need issue for audio pr that goes off main".

**Why:** Josh, 2026-12-17: "we need a better ruleset for when to create issues and when not to". Corrects: on 2026-12-16 I drafted a comment sweep as an issue ("Comment Sweep") and called `save_issue`, and Josh rejected it. The `dispatch` skill's claim step told me to show a no-issue chore as a drafted issue and let the save prompt decide. That contradicted "No issue for a sweep" in [[feedback_sweeps_get_their_own_pr]] (2026-11-30). The claim step now points here. Each sibling keeps the detail of its own case, and this node holds the decision.
