---
name: feedback_folder_splits_from_3_files
description: "In volley a folder can split into a subfolder from 3 cohesive files, and 10 direct files is its hard limit. Between 3 and 10 the split is my judgement call on a clear shared subject. FIRES WHEN I place a new file in a volley folder, and WHEN I decide whether files need a subfolder."
metadata:
  parent: feedback_checks_and_limits
  node_type: memory
  type: feedback
---

**A folder can split from 3 files, and 10 is the hard limit.** In volley, a folder holds at most 10 direct files. Below that, I can move files into a subfolder as soon as 3 cohesive files share a subject. `CODE_STYLE.md` (Folder layout) holds both numbers. Josh, 2026-12-27: "the rule is soft move can occur on 3 while hard limit is 10". My reading, not Josh's words: between 3 and 10 the move is my judgement call, made on whether the files share a clear subject, such as mirroring a `scripts/` folder. Corrects: I told Josh that three interface tests in `tests/unit/components` did not need a `tests/unit/hud` folder because the folder held 6 files, as if 10 were the trigger for a split.
