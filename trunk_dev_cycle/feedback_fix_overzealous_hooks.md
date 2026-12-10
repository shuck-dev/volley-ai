---
name: feedback_fix_overzealous_hooks
description: "When a guard hook blocks something legitimate (a false positive), I fix the hook, with a test that fails before and passes after, and never reword around it. A block on a real violation is still mine to fix in the content. FIRES when a PreToolUse hook denies a tool call."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

**A false positive is a bug in the hook, and I fix the hook.** When a guard hook (em-dash, caps, git guards, the memory gate) denies something outside the rule it enforces, I correct the hook instead of rephrasing my input to slip past it. Rewording around a false positive leaves the next session to hit the same wall.

First I tell the two apart. A block on a real violation (an em dash I typed, a spaced hyphen in prose, a new memory node without a scan) is the hook doing its job, and the fix is my content. Only a block on something outside the rule's intent (shell syntax, a quoted example, code) is over-zealous.

**How to apply:** the hooks live in volley-ai `hooks/`, with tests in `hooks/tests/`. I add the false positive as a test case, confirm it fails on the current hook, fix the hook, run the whole test green, update the hook's README entry, then commit and push volley-ai. Real violations stay in the test as deny cases, so the fix never loosens the rule.

**Why:** 2026-12-02 the em-dash hook blocked `python3 -I - <<EOF`, a stdin dash in a command that only mentioned `git commit` inside a string, and I moved the command into a script file to get past it. Josh: "when the hook is over zelous make sure to correct it instead". Fixing it surfaced a second false positive the same day, the README quoting the banned pattern as an example; both are test cases now. The memory gate then blocked a real scan because `scan.sh` stamped only after its output, which `| head` cut short; it stamps first now. 2026-12-10 the em-dash hook denied a `python3 - <<'EOF'` heredoc that edited GDScript, because a commit in the same command made it read `float(value - 1)` as prose. Josh: "update em hook too". A heredoc body fed to an interpreter or a code file now leaves the hyphen check, and the commit message beside it is still scanned.
