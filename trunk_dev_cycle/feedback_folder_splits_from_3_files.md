---
name: feedback_folder_splits_from_3_files
description: "In volley a folder can split into a subfolder from 3 cohesive files, and 10 direct files is its hard limit. Between 3 and 10 the split is my judgement call on a clear shared subject. When a new file would take the folder over 10, the files that share a subject move into a subfolder, in a chore PR of its own that merges before the feature. FIRES WHEN I place a new file in a volley folder, WHEN a folder would go over 10 files, and WHEN I decide whether files need a subfolder."
metadata:
  parent: feedback_checks_and_limits
  node_type: memory
  type: feedback
---

**A folder can split from 3 files, and 10 is the hard limit.** In volley, a folder holds at most 10 direct files. Below that, I can move files into a subfolder as soon as 3 cohesive files share a subject. `CODE_STYLE.md` (Folder layout) holds both numbers. Josh, 2026-12-27: "the rule is soft move can occur on 3 while hard limit is 10". My reading, not Josh's words: between 3 and 10 the move is my judgement call, made on whether the files share a clear subject, such as mirroring a `scripts/` folder. Corrects: I told Josh that three interface tests in `tests/unit/components` did not need a `tests/unit/hud` folder because the folder held 6 files, as if 10 were the trigger for a split.

**When a folder would go over 10, I move the files that share a subject into a subfolder.** Placing a file somewhere else so that the count fits is a sidestep, the folder form of squeezing under a limit ([[feedback_a_tripped_limit_names_its_cause]]). Josh, 2026-12-31, choosing the subfolder: "yes sub the other is trying to sidestep". The general rule is my reading, not Josh's words. Corrects: on SH-689 (Extract Inline UI Components), `scenes/hud` held 9 files and I needed to add two. I proposed putting `hud.tscn` in `scenes/` beside `court.tscn`, so that `scenes/hud` would land on exactly 10, and offered the subfolder second.

**The split goes in its own chore PR, which merges before the feature.** When a feature trips the limit, I move the existing files into subfolders on a `chore/<slug>` branch off main, with no issue. Once it has merged, I merge main into the feature branch. A new file that goes into a subfolder that already exists stays in the feature PR. Josh, 2027-01-01, about #1908 (feat!: let Sam play alone first): "next time do a subfolder as a chore pr instead of in same". The no-issue rule, the merge order and the new-file case are my reading, not Josh's words. Corrects: on #1908 the folder check refused `assets/ui/upgrades` at 32 files, and I sorted every icon into subfolders inside the feature PR. Those moves made up most of its changed files and buried the feature. #1908 stays as it is, because he said next time.
