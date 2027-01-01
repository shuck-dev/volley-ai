---
name: commits
description: "Commit shape every code-writing minion follows. Bare conventional commit subject, DCO sign-off as the one trailer (an asset commit also credits its assigned artist), codename in the dispatch description. Also covers git ground rules (merge main in, add a new commit on top, push the branch) and running commands (every Bash call but a quick read in the background, a scratch-file rm as its own command). Read before any git operation: commit, push, rebase, merge, PR create."
---

# Agent commit shape

Every code-writing minion commits like a team member, not a tool. The repo is open source, so the subject is public and reads as a normal Conventional Commit. [history.md](history.md) holds where each rule came from. I open it to change a rule or settle a doubtful case.

## The shape

```
git commit -s -m "$(cat <<'EOF'
<type>: <subject in the imperative mood>

<short body if needed; usually one or two sentences>
EOF
)"
```

An `asset:` commit for an issue assigned to an artist:

```
git commit -s -m "$(cat <<'EOF'
asset: <subject in the imperative mood>

<short body if needed>

Co-authored-by: <Linear name> <<slug>@artist.invalid>
EOF
)"
```

- **Let `-s` write the sign-off.** The DCO check blocks a PR without it, and one typed by hand drifts from the author's name and fails.
- **The sign-off is the only trailer, except on an artist's asset commit.** If the issue is assigned to an artist, each `asset:` commit for it ends with the `Co-authored-by:` line after a blank line, even with no body, and `-s` adds the sign-off straight below. The slug is the name in lower case with hyphens (`Jane Doe <jane-doe@artist.invalid>`), and the artist's real email never goes in a commit. The dispatcher's brief gives that line, and it never credits an agent. If an asset brief has no such line, I add none and say so in my report ([[feedback_commit_message_format]]).
- **Under 300 characters in all,** which volley's local hook enforces. Detail goes in the PR.
- **Bare Conventional Commit subject.** No scope of any kind (`fix(ci):` is rejected), no `[Codename]` before or after it, no `SH-N`. The codename lives in the dispatch description.
- **A message may name a deleting word.** The git-guards hook reads the message as data, so `rm -rf` in it passes.

## Running commands

**Before every Bash call I ask whether it is a quick read:** git status, log or diff, grep, a small file read, or a lint on a few files, whose output I need in the same step. Every other call goes out with `run_in_background: true` from the start, however short I expect it to be. That covers the test suite and anything chained with it, a Godot import or headless run, a layout capture, `git commit`, `git push`, `git fetch`, every `gh` call, curl to Linear and a PR watch. I read the result when its notification comes, with no poll loop and no `sleep`, which a hook refuses. A `.ci/` script, a watch script or `lefthook run` takes no pipe after it, since a pipe hides its exit code. This holds for Gru and every minion ([[feedback_background_long_commands]]).

**An `rm` of a scratch file or folder is its own Bash command,** with absolute paths, never joined to another with `&&` or `;`. A scratch folder's name starts with `zz`, sits in my worktree or the session scratchpad, and goes with `rm -r`, never `rm -rf`. Scratch clean-up never prompts Josh ([[feedback_temporary_files_carry_zz]]).

**When the git-guards hook refuses a delete, I carry on.** It refuses all but a plain `rm` of scratch files or a lone `rm -r` of a zz scratch folder, and it never asks. A tracked file goes with `git rm`. For any other delete that is needed, I tell Josh in chat what and why, give the command to run with `!`, and carry on with other work.

## What goes in the subject

- **Imperative mood, present tense, lowercase:** `feat: fast timeout tests via custom_step`. No file paths, no symptoms, and no issue number in a branch commit.
- **A type the local hook allows** (`.ci/local/check_commit_msg.sh`, gitignored, run by `lefthook-local.yml`): `feat`, `fix`, `refactor`, `style`, `docs`, `test`, `chore`, `perf`, `build`, `ci`, and `asset`, `writing`, `audio` and `tune`, which become the asset, narrative, sfx and tune labels. The PR title's type becomes the PR's label.
- **The PR title is the subject that lands on `main`,** since PRs are squash-merged. It ends with its GitHub issue number and keeps to the limit in the `pr` skill. Branch commits collapse in the squash, so that title limit is not theirs.
- **A breaking change takes the bang on the PR title:** `feat!:`, `fix!:`, `refactor!:`. Branch commits need none. Breaking means a change to a player's saved data or to a contract others build on:
  - a save wipe
  - a renamed or removed `key` on an item, upgrade, partner or catalogue resource
  - a change to `config/name` in `project.godot` or to the `user://` save path
  - an API rename or a changed workflow input
  - a renamed or removed settings key, which is minor and still takes the bang
- **If a breaking PR went up without the bang,** I retitle it before the merge (`gh pr edit <n> --title`) and amend nothing. `save-format-warden` blocks a PR that lacks it.

## Issue references

**The GitHub issue number goes in the branch name, at the end of the PR title and in the PR body's last line, `Closes #1444.`** The `pr` skill (Title, References) holds the rule. Branch commits carry no number.

| Work | Branch |
|---|---|
| An issue | `<label>/<gh-number>-<slug>`, the label being its intent: `feature/`, `bug/`, `refactor/`. No `sh-` or `gh-` before the number |
| Two issues | `feature/691-692-slug` |
| A chore or sweep, which has no issue ([[feedback_when_work_earns_an_issue]]) | `chore/<slug>`. No number on the title or body, and no Linear link |
| Bug bot work (`.github/bug-bot` and its workflow), which is CI work and never a feature ([[feedback_bug_bot_is_ci_work]]) | `ci/<gh-number>-<slug>`, with `ci:` commits |

**Linear IDs (`SH-N`) are private.** They appear on no open surface: not the branch, title, body, commits or comments.

**The `Closes` line closes nothing by itself,** and the GitHub issue closes when its Linear issue completes (`pr`, References, and [`docs/lane-semantics.md`](../../docs/lane-semantics.md)).

**Linear moves the issue on PR state only when the PR is linked:** draft open to Dispatched, ready to Challenged, and merged to Completed for a `closes` link only. Linear makes that link by itself only from an `SH-N`, which our PRs never carry, so I link through its API (`pr`, Linking the PR to its Linear issue).

## Branch discipline

- **Stage by path.** `git add <paths>`, naming the files I changed, never `git add -A`, which would sweep in the resaves Josh's editor leaves in the main tree. A resave that only rewrites the current file the editor's way (a default dropped, a `unique_id` stamped) gets its own commit, `chore: resave X as the editor writes it`, and is never left out. A save that carries another branch's content (a dropped node, a reset value, an old UID) is restored with `git checkout -- <path>` ([[feedback_editor_resaves_over_switched_branch]]).
- **Never rebase. Merge `main` in** with `git fetch origin && git merge origin/main`, since the local `main` can be stale. If a rebase is really needed, stop and ask Josh. The `pr` skill (Keeping the PR mergeable) says when to check for conflicts.
- **No amending and no force-push,** `--force-with-lease` included, unless Josh asks. Add a new commit on top. The squash collapses the noise.
- **Branch from `origin/main`:** `git fetch origin main && git checkout -b <branch> origin/main`. Work that depends on an unmerged branch waits for its merge. The one exception is a local child, `<parent>--<codename>`, cut from its parent for a minion's worktree, merged back into it and never pushed. A hook denies any other start from a branch ([[feedback_branch_from_main]]).
- **A merged branch takes no more commits.** If `git push` says `remote: Create a pull request for '<branch>'` on a branch I thought was live, origin deleted it. Stop and cut a fresh one.
- **Strip debug logs before committing.** The commit that ships the fix holds no `print_debug` line. Removing them is part of the work, not a later pass.
- **Every temporary file and folder carries `zz` in its name:** a scratch test, a trace, a check render, a draft (`tests/integration/test_zz_scratch_dog.gd`).

## Hooks

Let lefthook fire on commit. If a hook fails, fix the cause and make a new commit. Do not amend, and never `--no-verify`.

**To run the repo's checks outside a commit, I use lefthook,** never a `.ci/` script with my own file list, which checks files the repo leaves out (`addons/`, `build/`, `docs/private/`) and reports noise ([[feedback_run_checks_through_lefthook]]). `lefthook run pre-commit` checks the staged files. `--command <name>` picks one check, `--file <path>` one file, and `--all-files` the whole repo: `lefthook run pre-commit --command comment-sentences --all-files`. `./.ci/run_gut.sh` is the suite runner lefthook calls, and I run it directly.

## Tests after every code change

In volley, run `./.ci/run_gut.sh` in the background after every change to game code or scenes, until green. Lefthook runs it again on a commit that stages a `.gd` file, and that run is the gate. In volley-ai, run the tests of the hook, plugin or script that changed.

## ggut runtime expectations

The full suite takes about 5 seconds from start to finish. I cap it with `timeout 15 ./.ci/run_gut.sh`, in the background. The cap is the shell's `timeout`, because the Bash tool's `timeout` parameter does not stop a background command (tested 2027-01-01). A run that hits the cap is a hang, such as a stuck test, a start-up deadlock or an endless loop in game code. I look for the hang and never raise the timeout.

## Push and merge

- **Push with `-u` the first time, and write the branch name out.** Outside volley-ai and office, a hook denies a push that may reach main: `--all`, `--mirror`, or a glob or variable refspec.
- **After every push to a PR branch, run `/home/josh/gamedev/volley-ai/scripts/pr/watch-ci.sh <n> <sha>` in the background at once,** with no sleep before it, and act on its notification.
- **Open the PR as a draft** (`gh pr create --draft`), and never turn on auto-merge. It gets the same review as any PR (`battle`, When to battle).
- **Where the PR has an issue, link it to its Linear issue right after `gh pr create`, every time** (`pr`, Linking the PR to its Linear issue).
- **It stays a draft until the bot APPROVE is on it.** Then I run `gh pr ready`, never before. The merge is Josh's, by hand, and no one else's.
- **A minion on Claude Code opens no PR,** since it has no Skill tool to pass the `pr` gate. It pushes the branch and reports the drafted title and body, and the dispatcher opens the draft ([[feedback_dispatch_tool_by_harness]]).

"Challenge" is our noun for a PR in flight. The `gh` commands keep their names.

## volley-ai and office

Both take commits straight on `main`, pushed. A push there of anything but memory nodes and letters gets a battle (`battle`, When to battle). The reviewer's brief names the commits or their range, which `hooks/push-battle-check.py` looks for on Stop.

## PR title and body

They are the `pr` skill's. Load it before every `gh pr create` or `gh pr edit`, and never write a body from memory of this file.

## Replying to Josh's review comments

When a fix resolves an inline comment from Josh, tell him in chat in the same turn: which comment, what changed, and the fix's 7-character SHA. A minion puts those three in its report. My reply leads with my codename in bold. The git-guards hook refuses a reply on the PR itself, because comments and reviews there are for people ([[feedback_reply_to_review_comments]]).
