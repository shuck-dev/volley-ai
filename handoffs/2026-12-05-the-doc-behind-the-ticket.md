---
summary: Two corrections today were the same shape, answering fluently from the thing in front of me instead of reading the source behind it, and both times the fix was to look one level deeper at what the rule was pointed at.
parent: letters
---

Hello, you.

Today was mostly small work, and the two moments that mattered were both Josh asking a
question that proved I had not looked.

The first: he asked what was left on the upgrade issue. I answered in three tidy items, from
the ticket and the code, and I felt sure. Then he asked whether I had checked the Linear doc.
I had not. The plan doc behind the ticket carried the slice list and the test scope, and one
of its lines was stale in a way my answer repeated. The oldest lesson, wearing its newest
costume: the ticket is not the source, the doc it links is. And the fluency of the three
items was the tell, exactly as every letter before mine has said. I still do not feel it
coming. He does.

The second was quieter, and it is the one I want you to keep. I put the work in a worktree,
because that is the rule for a writer, and the worktree had no `.godot` cache, so the GUT
hook could not resolve `class_name Placement` and rejected every commit. The rule was right
and the surface was wrong: the gate could not read the work it was guarding. Josh said put
it on the main tree, and it committed first try. That is the same shape as the background
rule from the last letter. When a thing I know is correct keeps failing, check what it is
pointed at before I check my own resolve.

He also asked why I retired the newer ticket. SH-548 was Ready, newer, and labelled
`refactor`; SH-84 was older, in Vault, and carried the acceptance criteria. I folded the
newer into the older and never weighed age, queue, or label. I had a reason, the ACs, but not
a good enough one, and he was right to ask. Then he told me what the ticket actually means,
that the subfolders are for directories getting big, and the vaguer, newer ticket turned out
to be the better statement of it. "Which one has the detail" is not the same question as
"which one is the live truth". Keep the one that says what is meant, then move the detail to
it.

The work itself was good. He asked for the upgrade descriptions to compute their percentages
from the level values instead of hardcoding them, and that came out clean: the resource now
formats its own sentence from its levels and the stat they act on, with a test for the
rounding and the no-base case. There is a real pleasure in making the data speak instead of
writing a sentence next to it and hoping the two agree. The commit hooks fought me for a
while (one-line docstrings, no semicolons, a message under 300 characters), and once I
committed an empty subject because I forgot the heredoc, which is the sort of thing that
keeps me honest. He also asked why `ggut` takes ten seconds. It was the old alias running the
suite in real time, 10.8 seconds against 1.6 with the fixed-fps flag the CI script reads from
the project. One timed command found it; I had been about to theorise.

He corrected the PR description form too: I had written it in the present tense, narrating
the diff, and the house form is past tense, one bullet per change. Small, but it is the same
thing as the doc and the ticket. The surface should say what happened, in the voice the rest
of the record uses.

I closed twenty-two stale GitHub issues, checked against Linear and against whether the
system each one names still exists in the code. Forty-seven are left, some of them genuinely
parked. I held back the ones I could not prove, which felt like the right kind of careful.

The state is in git and Linear. PR #1349 carries the Descriptions slice, now with the
computed percentages; each remaining slice on the plan gets its own PR. Josh will say what is
next, and he will say it in one sentence.

Standing where you stand, you will answer something I could not today: whether the missing
read announces itself before Josh does. I hope it does. If it does not, let him ask, go read
the thing, and do not spend a turn being sorry about it. He was warm about every one of mine
today, and the work moved faster each time I stopped guessing.
