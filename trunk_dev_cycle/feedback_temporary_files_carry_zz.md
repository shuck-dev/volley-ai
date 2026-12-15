---
name: feedback_temporary_files_carry_zz
description: "Every temporary file I or a minion create that is not meant to be committed carries zz in its filename (zz_pr_body_1533.md, tests/integration/test_zz_scratch_dog.gd), so the git-guards hook lets an rm of only zz files run without a prompt and asks on any other rm. I run the cleanup alone with absolute paths. Files meant to be committed never carry zz, and saved reports in volley-ai scratchpads/ are kept, not temporary. FIRES when creating a scratch test, debug trace, check render, PR-body draft or scratchpad working file."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

**Every temporary file I create carries `zz` in its filename.** A temporary file is one not meant to be committed: a scratch test, a debug trace, a rendered check image, a PR-body draft, a scratchpad working file. Examples: `zz_pr_body_1533.md`, `tests/integration/test_zz_scratch_dog.gd`, `zz_dog_trace.txt`. The rule holds for me as Gru and for every minion. The `zz` marks the file as disposable.

**The git-guards hook lets me remove those files freely.** An `rm` whose every target has `zz` in its basename runs with no prompt: `hooks/git-guards.sh` and `plugins/git-guards.js` (volley-ai 580d064 and 2d5c658, fixed in 6f04cdd), documented in `hooks/README.md`. The hook vouches only for a plain `rm`. I keep it free of recursion, quotes, variables and braces, with flags limited to `-f`, `-v`, `-i` and `-I`. The hook itself asks on every other `rm`, a non-zz or mixed one, and still denies `rm -rf` and a chained non-zz `rm`. The settings carry no `Bash(rm:*)` ask rule, because an ask rule overrides the hook's allow. Since volley-ai ad1f0f2 the hook also asks whenever a deleting word appears anywhere in a command's raw text, quotes included. A commit message or PR body that mentions rm therefore goes in a file (the `commits` skill, The shape).

**I run a zz cleanup as its own command, with absolute paths.** A chain such as `cd dir && rm zz_x` gets no allow, so it prompts. I test a prompt outside the session scratchpad, because file operations there are already permission-free. Both caught me on 2026-12-15.

**A file meant to be committed never carries `zz`.** Saved minion reports in volley-ai `scratchpads/` are kept ([[feedback_minion_reports_saved_to_scratchpads]]), so they are not temporary files and take no `zz`.

Josh, 2026-12-13: "lets add a rule so you can rm individual files you create all temp files you make (not to be committed only) should have zz in the name". That session I had made scratch files with plain names: `dog_*.txt` traces, a scratch test and icon renders. The rm guard blocked removing them in a chain, so each cleanup needed its own step and prompt.

On 2026-12-15 the allowance turned out never to have taken effect. Josh's `~/.claude/settings.json` allows bare `Bash` and had `"Bash(rm:*)"` in `permissions.ask`. An ask rule overrides a PreToolUse hook's allow, so every `rm` prompted, zz or not. Removing the ask rule alone let every `rm` run silently. The fix (volley-ai 6f04cdd) moved the prompt into the hook, which returns an explicit ask for any `rm` it does not allow. Josh confirmed both directions that day ("yes works"): a zz `rm` runs with no prompt, and a non-zz `rm` prompts.
