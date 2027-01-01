# Where the commits rules came from

`SKILL.md` holds the rules in use. This file holds why each one exists: the full text of the skill as it stood on 2027-01-01, with Josh's words, the PRs and what each rule corrects. Where the two differ, the rules in use win. Open this file to change a rule, settle a doubtful case or bring back a rule that was cut. A new rule goes in `SKILL.md` as one short line, and its source and examples go here.

The change is part of SH-814 (Shorter Skills). Claude Code keeps the first 5,000 tokens of a skill after compaction. At about 3 characters a token, measured from a session's usage log, this one ran over at 15,725 characters.

## Changes since

- **An `asset:` commit credits the artist its issue is assigned to.** Josh, 2027-01-01: "for asset commits add the colab trailer depending on" and "on issue assigned to". Between those parts he gave the artists' addresses, which stay out of this public repo. [[feedback_commit_message_format]] holds the rule and marks which parts are Gru's.
- **That credit carries the artist's name and a placeholder address, in place of their Linear email.** Josh, 2027-01-01: "2 scrub email leave name". The `<slug>@artist.invalid` form is Gru's, chosen after two public commits read through GitHub's API listed their `.invalid` co-authors by name with no account.

## The skill before it was shortened

"Commit shape every code-writing minion follows. Bare conventional commit subject, DCO sign-off as the one trailer, codename in the dispatch description. Also covers git ground rules (merge main in, add a new commit on top, push the branch) and running commands (every Bash call but a quick read in the background, a scratch-file rm as its own command). Read before any git operation: commit, push, rebase, merge, PR create."

# Agent commit shape

Every code-writing minion commits like a team member, not a tool. The repo is open source; the subject is a public surface and reads as a normal Conventional Commit.

## The shape

```
git commit -s -m "$(cat <<'EOF'
<type>: <subject in the imperative mood>

<short body if needed; usually one or two sentences>
EOF
)"
```

- `-s` for the DCO sign-off (`Signed-off-by: ...`). The DCO check blocks challenges without it. **Let `-s` generate the sign-off.** Git derives `Signed-off-by:` from your user config, so it always matches the author name. Typing it by hand is how the name drifts and DCO fails.
- **Bare Conventional Commit subject.** `<type>: <subject>`. No `[Codename]` prefix or suffix, no `SH-N` prefix, no `(sh-N)` scope. Codename lives in the dispatch description, not on the commit.
- **One trailer: `Signed-off-by:`, from `-s`.** The git author field carries authorship; the sign-off satisfies DCO. That pair is the whole footer.
- **A message that names a deleting word goes in `-m` like any other.** The git-guards hook judges the parsed command and reads a commit message as data, so one that says `rm` or `rm -rf` passes.

## Running commands

**Before every Bash call I ask whether it is a quick read.** A quick read is git status/log/diff, grep, a small file read or a lint on a few files, whose output I need in the same step. Every other call goes out with `run_in_background: true` from the start, whatever I expect it to take. That covers `./.ci/run_gut.sh` and any command chained with it, a Godot import or headless run, a layout capture, `git commit`, `git push`, `git fetch`, every `gh` call, curl to Linear and a PR watch. I read the result on its completion notification, with no poll loop and no `sleep` before reading an output file I didn't write. This holds for Gru and for every minion. Josh, 2026-12-10: "test runner goes in background too". Josh, 2026-12-13: "remember to run terminal commands in background". Josh, 2026-12-20: "you still run stuff in foreground and i get this prompt". Corrects: the foreground `git commit`, `git push`, `gh pr create`, `./.ci/run_gut.sh` and capture runs of 2026-12-20 ([[feedback_background_long_commands]]).

**An `rm` of a scratch file or folder is its own Bash command.** I never chain it to another command with `&&` or `;`, and I give it absolute paths. A scratch folder's name starts with `zz`, and it sits in my worktree or the session scratchpad. It goes with `rm -r <absolute path>`, never `rm -rf`. Scratch clean-up never prompts Josh. The git-guards hook denies a scratch `rm` chained with another command. Corrects: on 2026-12-20 the infra-implementer Vic ran `git show HEAD:hooks/cycle-capacity.py > hooks/zz-old.py && ... && rm hooks/zz-old.py hooks/tests/zz-old.test.sh`, and the whole line went to Josh. On 2026-12-21 Clover's `rm -r .../clover-1747/tests/zz_touch` prompted him: "got rm prompt should not have" ([[feedback_temporary_files_carry_zz]]).

**When the hook refuses a delete, I carry on.** It refuses every delete but a plain `rm` of scratch files or a lone `rm -r` of a zz scratch folder, and it never asks. For a tracked file I use `git rm`. For any other delete that is needed, I tell Josh in chat what and why, give the command to run with `!`, and carry on with other work. Josh, 2026-12-26, to the proposal that the hook refuse instead of ask: "yes refuse" ([[feedback_temporary_files_carry_zz]]).

## What goes in the subject

Imperative mood, present tense, lowercase. Conventional Commit type required, one of the types Josh's local hook (`.ci/local/check_commit_msg.sh`, gitignored, run by `lefthook-local.yml`) allows: `feat`, `fix`, `refactor`, `style`, `docs`, `test`, `chore`, `perf`, `build`, `ci`, plus `asset`, `writing`, `audio` and `tune` for the asset, narrative, sfx and tune labels. The release drafter turns the title type into the PR's label. No file paths, no symptom descriptions, no issue number in a branch commit's subject. Example: `feat: fast timeout tests via custom_step`. The PR title, which is the subject that lands on `main`, ends with its GitHub issue number and keeps to the length limit in the `pr` skill. Branch commits collapse in the squash, so they carry no number and have no such limit.

For breaking changes, I put the bang on the type: `feat!:`, `fix!:`, `refactor!:` and so on. Breaking means anything that changes a player's persisted data or a contract others build on: a save wipe, a renamed or removed `key` on an item, upgrade, partner or catalogue resource (saves reference it), a change to `config/name` in `project.godot` or the `user://` save path (saves move), an API rename, a workflow-input shift. A renamed or removed settings key is breaking at minor severity: it resets one preference, and it still takes the bang. PRs are squash-merged, so the PR title is the subject that lands on `main`, and the PR title carries the bang. The branch's commits collapse in the squash and need no bang. When a breaking PR went up without the bang, I retitle it (`gh pr edit <n> --title`) before merge. Josh, 2026-12-08: "yes we can make settings minor breaking", and he confirmed the same day that a missing bang is fixed by retitling the PR rather than amending commits. The `save-format-warden` reviewer blocks a breaking change whose PR title lacks the bang. Autolabel maps the bang to the `breaking` label and release-drafter groups it under Breaking Changes.

## Issue references

**The GitHub issue number goes in the branch name, the PR title and the PR body.** The repo is open source; readers follow GitHub links, not Linear. The branch is `<label>/<gh-number>-<slug>`: the prefix is the issue's intent label (`feature/`, `bug/`, `refactor/`), then the GitHub issue number with no `sh-` or `gh-` prefix. When a branch covers two issues, chain the numbers: `feature/691-692-slug`. A chore or sweep has no issue ([[feedback_when_work_earns_an_issue]]), so its branch is a plain `chore/<slug>` (the branch guard requires a number on `feature/`), its PR title and body carry no number, and its PR is not linked to Linear. Bug bot work (`.github/bug-bot` and its workflow) is CI work, never a feature: its branch is `ci/<gh-number>-<slug>` (`ci/1710-bug-bot-claim`), and its commits are `ci:` ([[feedback_bug_bot_is_ci_work]]). Linear IDs (`SH-N`) are private and appear on no open surface: not the branch, not the title, not the body, not commits, not comments.

**What each surface carries.** The branch name carries the number after its label. The PR title ends with it: `feat: play rallies out between sessions #1444`. The PR body ends with the line `Closes #1444.`, which makes GitHub show the link in the PR's sidebar. Branch commits describe the change and carry no number. The `pr` skill (Title, References) holds the rule, and its `history.md` holds Josh's words.

The `Closes` line itself closes nothing because volley's "Auto-close issues with merged linked pull requests" setting is off. The GitHub issue does close when its Linear issue reaches Completed, which is expected (the `pr` skill, References). If the setting is ever turned back on, `Closes` closes the issue on merge. See [`docs/lane-semantics.md`](../../docs/lane-semantics.md).

**Linear transitions: the Shuck team PR automations move the issue on PR state** (draft open to Dispatched, marked-ready to Challenged, merged to Completed). BUT those automations only fire on a PR that Linear has *linked* to the issue, and Linear forms that link by finding a Linear ID (`SH-N`) in the branch name, PR title, or PR body. A fully GitHub-facing PR with no `SH-N` anywhere is unlinked, so it drives no transition. Link the PR through the Linear API, with the link kind the `pr` skill sets out (Linking the PR to its Linear issue), which keeps `SH-N` on Linear.

## Branch discipline

- **Stage by path.** `git add <paths>`, naming the files I changed. In the main tree Josh's editor leaves uncommitted resaves, and `git add -A` would sweep them into my commit. An editor resave of a tracked file into its own form I commit as its own commit on the branch, `chore: resave X as the editor writes it`, never leaving it out ([[feedback_editor_resaves_over_switched_branch]]).
- **Never rebase; merge `main` in.** Use `git merge main`, never `git rebase`. If a rebase is genuinely needed, stop and ask Josh. Josh merges challenges, not minions. When to check a PR for conflicts lives in the `pr` skill (Keeping the PR mergeable).
- **No amending, no force-push.** Add a new commit on top instead of `--amend`. Don't `push --force` or `--force-with-lease`. Intermediate noise is fine; squash-merge collapses it. Only amend or force-push when Josh explicitly asks.
- **Branch from `origin/main`.** I cut every branch with `git fetch origin main && git checkout -b <branch> origin/main`, never from another branch, whether that branch is merged, open or unpushed. We work trunk-based. A follow-up that depends on unmerged work waits for that work to merge, then branches from main. The `git-guards.py` hook denies any other start point. After a challenge merges, its branch takes no more commits. If `git push` reports `remote: Create a pull request for '<branch>'` on a branch the minion thought was live, origin deleted it; stop and cut a fresh branch off `origin/main`. Corrects: #1744, cut from #1716's branch before #1716 squash-merged, which then listed #1716's 44 original commits ([[feedback_branch_from_main]]).
- **Strip debug logs before committing.** Every `print_debug` line is instrumentation that stays on the debug branch. Strip them before the commit that ships the fix. The revert is part of the work, not a cleanup pass later.
- **Name every temporary file and folder with `zz`.** A scratch test, debug trace, check render or draft not meant to be committed carries `zz` in its filename (`tests/integration/test_zz_scratch_dog.gd`), and a plain `rm` of only zz files, run as its own Bash command, runs with no prompt (Running commands, [[feedback_temporary_files_carry_zz]]).

## Hooks

Let lefthook fire on commit. The pre-commit runs the full GUT suite, so I run every `git commit` with `run_in_background: true` ([[feedback_background_long_commands]]). If a hook fails, fix the underlying issue and create a new commit; do not amend, do not `--no-verify`.

To run the repo's checks outside a commit, I run the standard lefthook hooks, not my own invocation of a `.ci/` script with my own file list. Lefthook carries the real globs and exclusions (`addons/`, `build/`, `docs/private/`). A custom call checks the wrong files and reports noise. `lefthook run pre-commit` checks the staged files. `--command <name>` runs one command within it, `--file <path>` names a file and `--all-files` takes the whole repo, and each keeps the command's globs and exclusions: `lefthook run pre-commit --command comment-sentences --all-files`. `./.ci/run_gut.sh` is the suite runner lefthook itself calls, and I run it directly. Josh, 2026-12-13: "thats fine just note to run standard lefthook instead of custom". Corrects: `.ci/check_comments.py $(git ls-files '*.gd')`, which swept in the third-party `addons/gut` files that lefthook and CI exclude and reported a check failure that was not one ([[feedback_run_checks_through_lefthook]]).

## Tests after every code change

Run `./.ci/run_gut.sh` with `run_in_background: true` after every code change. Iterate until green. Lefthook fires GUT on `git commit`; that is the gate, not a manual sweep.

## ggut runtime expectations

The full GUT suite runs under a few seconds. Post-Vector-Squared budget is a hard 2 seconds, with a CI gate enforcing it. Never set multi-minute Bash timeouts on a `ggut` invocation; if the suite isn't done in 5 seconds something is wrong (test hang, init-order deadlock, infinite loop in production). Investigate the hang, don't extend the timeout. If the test count makes you suspicious, recall: 488 tests in under 2s is the post-rework normal.

I keep the hard cap on the suite itself: `timeout 5 ./.ci/run_gut.sh`, run in the background (Running commands). If it hits the timeout, that's a real hang, not a slow suite.

## Push and merge

Push the branch with `-u` on first push, in the background like every terminal command but a quick read. I write the branch name out. Outside volley-ai and office, the git-guards hook denies a push that may reach main: `--all`, `--mirror`, or a glob or variable refspec. After every push, I run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background for the pushed sha, straight after the push with no lead-in sleep, and act on its notification ([[feedback_background_long_commands]]). **Open the challenge as a draft** (`gh pr create --draft`); every challenge opens draft and stays draft until the bot APPROVE lands on it. A draft cannot merge, so once the bot approval is on the PR I switch it ready with `gh pr ready`. Josh still merges by hand; ready is not the merge. A draft gets the review the battle skill's When to battle sets, the same as any challenge. After `gh pr create`, do not enable auto-merge. A minion dispatched on Claude Code has no Skill tool to pass the `pr` skill gate, so it pushes the branch and reports the drafted title and body, and the dispatcher opens the draft PR ([[feedback_dispatch_tool_by_harness]]).

**Where the PR has an issue, link it to its Linear issue right after `gh pr create`, every time,** through the Linear API: the `pr` skill (Linking the PR to its Linear issue) has the command and the link kind. The `gh` command names stay literal; the noun for the work in flight is "challenge."

Do not merge yourself; the merge is Josh's by hand. I switch the challenge ready with `gh pr ready` once the bot APPROVE is on it, never before.

## volley-ai and office

Both take commits straight on `main`, pushed. A push there that touches `skills/`, `agents/`, `minions/`, `hooks/`, `plugins/` or `scripts/` gets a battle (the `battle` skill, When to battle), and the reviewer brief names the commits or their range, which `hooks/push-battle-check.py` looks for on Stop.

## PR title and body

The title and body are the `pr` skill's: load it before every `gh pr create` or `gh pr edit`, and do not write a PR body from memory of this file.

## Replying to Josh's review comments

When a fix lands that resolves an inline review comment from Josh, reply to that comment via `gh api repos/.../pulls/<n>/comments/<id>/replies`. Lead with your codename in bold (`**Feldspar**`, `**Hornfels**`, `**Gru**`); name the fix SHA in short form (7 chars); under 30 words. Don't silently push and let the thread hang open.

## What this skill replaces

Consolidates:
- `feedback_agents_commit_like_team.md`
- `feedback_agent_role_trailer.md`
- `feedback_sign_commits_dco.md`
- `feedback_no_amend_no_force.md`
- `feedback_dont_run_hooks_manually.md`
- `feedback_breaking_change_bang.md`
- `feedback_enable_auto_merge_on_create.md`
- `feedback_merge_not_done.md`
- `feedback_never_merge_prs.md`
- `feedback_never_rebase.md`
- `feedback_run_tests_after_changes.md`

It also absorbs the commit-side ground rules (never-rebase, no-amend, no-force, fresh branch after merge, ggut after every code change) that previously lived in `ai/PARALLEL.md`.
