# Handoff 2026-12-23: the dog's parts, and the writing guide

This follows `2026-12-23-levitation-cards-and-upgrade-folders.md` from the same day. Read live at 15:08.

## Where the work is
- Main thread: SH-742 (Dog Catches Balls), GitHub #1598, Ready, High, cycle Nigel. The plan is the Linear document "Dog Catches Balls: plan" on the issue. I read the plan against `fetcher_dog.gd` on main (392 lines, cap 400) and the plan still fits.
- Worktree `/home/josh/gamedev/volley-worktrees/gru-1598`, branch `feature/1598-compose-the-dog`, cut from main at `c0fba6b9`. It is imported, the suite passes 318/318, and nothing is written yet.
- The main tree `/home/josh/gamedev/volley` is on `bug/1760-first-tap-buys-upgrade`, which merged as #1774. The main tree lacks #1776, so a suite run or a commit of `.gd` files there still rewrites Josh's real save. I offered to switch it to main and Josh has not answered. His editor was open on it.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1778 (ci: stop the writing checks from blocking a merge) | Docs prose, British spelling and codespell run in their own job. Comments still block, because Josh said so. | Reviewed, CI green, `zaphod-approved`, ready | Josh merges |

Merged today: #1765, #1766, #1767, #1771, #1772, #1773, #1774, #1775, #1776, #1777.

## Waiting on Josh
- SH-742, for the second PR only: which balls the dog can catch (I said any ball in the air except one just thrown), and whether the dog catches while carrying (I said yes, if it has room).
- Whether to switch the main tree to main.
- SH-805 (Overnight Bug Bot Go-Live): whether to start step 2, the nightly run. I also asked whether a diagnosis is a comment or a Linear document. I would keep the document.
- SH-713 (Old Ball Starts Off Court): where the centre of the court is for the old ball. Cycle 21, not urgent.
- The commit hook still blocks on the same writing checks. I asked if those should only warn too.
- Older: does #1770's autoplay button read clearly as "on", and the brown plinth question on SH-736 (Ball Slot Shows).
- Worth a real phone: buying an upgrade with two taps in the web build (#1774).

## Next up
1. SH-742, first PR: split the dog into `Walker`, `Courier` and a longer `FetchPlanner`, with one errand transition. Play stays the same, except that the dog's size and depth follow where it stands. Josh playtests the walk home. Link the PR as `contributes`. It is a main PR, so it gets the full set of reviewers.
2. SH-742, second PR: `Catcher` and the `CATCHING` errand, once Josh has answered. This one is `closes`.
3. SH-805, step 2, if Josh says yes. The steps are in the Linear document "Overnight Bug Bot: plan". Both dry runs with the new prompts passed, and both diagnoses (SH-709, SH-713) matched the code.

## The writing guide
- Josh said my writing swaps words in a bad sentence and does not go back to what the thing does. Research: `scratchpads/research/2026-12-23-claude-sentence-patterns.md`.
- `skills/voice-technical/SKILL.md` is changed and live, last at `277f03f`, reviewed. New rules: write from the thing, put the action after the noun and then who did it, repeat the name, keep the cause with its fact.
- Next, approved by Josh: split the guide into `voice-technical`, a new `voice-docs` and a review file, moving text only. The draft is done in `scratchpads/plans/2026-12-23-voice-split/`, with `zz-check-output.txt` showing that no old sentence was lost: 7,028 words in `voice-technical`, 1,523 in `voice-docs` and 3,155 in `review.md`, from 11,102. It is not live and has no reviewer yet. Waiting on Josh's yes. Then Sorrel lands it with the new link targets for `docs-and-writing`, `copy-reviewer`, `docs-tender`, `memory-keeper`, the `reviewers` skill and four nodes (`feedback_doc_wording_comments_update_voice_technical`, `feedback_features_belong_to_everyone`, `feedback_state_what_things_literally_do`, `feedback_state_positive_shape`). After that, cut the sentence rules down with Josh, a few at a time.
- When Josh comments on a sentence, the rule says only what he said.
- My full redraft was a mistake and is not live. It is on `docs/voice-technical-rewrite`, with no PR.

## In flight / uncommitted
- Minions: none running.
- `stash@{0}` "sh-744-levitation-cards" merged in #1773 and can be dropped.
- Volley worktrees: `capture-1767` and `moss-souls` are clean and merged, so they can go. `larkspur-1710` holds only an untracked `zz-msg.txt`. `teasel-pysplit-old` is clean, detached and old. I had offered to remove the first two and Josh had not answered.
- volley-ai worktrees: `gru-voice` (the redraft) and `bracken-prose` (`feat/prose-rules-hook`, dropped by Josh). Remove the `plugins/node_modules` link in `bracken-prose` as a link, because it points at the real folder in the main tree.
- Promised and not started: sort the icons in `assets/ui/upgrades` into folders that match the cards.
- When a queue kick next happens, check that `bot-withdraw-approval.yml` removes the approval. The return to draft works and took about 30 seconds on #1774.
- `~/.claude/settings.json` has a temporary Sonnet 5.6 override with a note. Remove both once plain `sonnet` resolves to 5.6 or newer.
- `usage/usage.jsonl` is modified by a plugin. Leave it alone.
