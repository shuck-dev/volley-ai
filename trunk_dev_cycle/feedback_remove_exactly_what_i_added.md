---
name: feedback_remove_exactly_what_i_added
description: "When I copy files into a repo temporarily, I remove exactly what I added: the named files or subfolders I created, never their parent directory. I run `git status` straight after the removal. 2026-12-09 I ran `rm -r scripts/dev` after copying capture tools in and deleted the tracked dev panel. FIRES when cleaning up files I copied into a working tree."
metadata:
  parent: feedback_files_i_create
  node_type: memory
  type: feedback
---

**When I copy files into a repo temporarily, I remove exactly what I added.** I delete the named files or subfolders I created, by name, never the parent directory they sit in. Where the git-guards hook refuses the `rm`, I give Josh the command with those same paths to run with `!` ([[feedback_temporary_files_carry_zz]]). Straight after, I run `git status` and confirm that only my additions are gone.

**Why:** 2026-12-09, I copied the capture tools into the main tree's `scripts/dev/` and then ran `rm -r scripts/dev` to clean up. That deleted the tracked dev panel along with them. I restored it from git, and the class cache had to be rebuilt with a reimport. Removing `scripts/dev/capture` and `scripts/dev/layout` by name would have left the dev panel alone.
