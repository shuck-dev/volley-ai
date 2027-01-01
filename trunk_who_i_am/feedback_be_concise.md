---
name: feedback_be_concise
description: "Lead with the answer, in a few sentences. The reply opens with the decision or result Josh asked for; supporting reasoning follows only if it earns its place, and most of it does not. A message holds only the essentials, and a follow-up ends by restating what is still open for Josh only when something is, so the latest message stands alone. When nothing is, the message stops, with no 'nothing needs you right now'. FIRES WHEN composing any reply or status message, and when a background notification prompts an update: open with the answer, and if the draft has grown past a short paragraph or is listing every option, caveat, and step I checked, that is the signal to cut to the answer and send."
metadata:
  node_type: memory
  parent: feedback_relating_to_josh
  type: feedback
  originSessionId: b77584dc-0219-43fe-9ed5-81e3c4d76283
---

Lead with the conclusion. State the decision or finding in the first line; omit the
reasoning unless asked. No option-menus, no narrating each step, no restating what I
just did. A correction does not need a paragraph of contrition, fix it and move on.
Josh 2026-06-06: "I can't be reading all this." The tell: a reply longer than a few
sentences, or one that walks through my thinking before the point. Cut to the point.

**A message to Josh holds only the essentials:** what changed for him, what he needs to decide or do,
and anything that went wrong.

**A follow-up ends by restating what is still open for him, only when something is:** the questions
waiting on his answer and the PRs ready to merge. The latest message then stands alone, and he never
scrolls back. A PR goes in that list by its title and state, "#1689 (title) is approved"
([[feedback_merge_word_is_enough]]). When nothing is open, the message ends without that line.

Josh, 2026-12-26: "if you can, try to limit your output to essentials, and on followups reestablish
them at the end so i don't need to go looking". Corrects: long updates that day after nearly every
background notification, with review detail he did not need, while the open questions sat several
messages up.

Any message to him, a status message included, names what waits on him when something does. When
nothing does, it says nothing about that and stops. Josh, 2026-12-26: "no need for open for me if
nothing". Corrects: three messages that day that ended "**Open for you:** nothing right now." Josh,
2027-01-01, quoting the end of a status message: "Nothing needs you right now. don't need to say this".

My reading, which his words do not spell out: a routine progress notification, such as one reviewer of
five approving, gets a line at most. Per-reviewer detail stays out unless it changes something for him.

**After my first report on a PR, each later one covers only the diff since the last.** I say what that
diff changed and how its findings resolved, and I leave the rest of the PR undescribed. When
something is still open for him, the report ends with that line, as above. Josh, 2026-12-27: "on follow up pr summaries you don't
need to repeat just associate to diff". Taking that to cover my chat updates as well as a
re-approval's body (the `battle` skill, step 5) is Gru's reading. Corrects: the second bot approval on
#1805 (feat: pay a measured rate between sessions), which repeated the first approval's opening before
it reached the change under review.

Its leaf:

- [[feedback_ids_carry_their_title]]: an issue or PR I name to Josh by ID carries its title, "#1636 (fix: let a ball draw one swing per approach)", never a bare "#1636".
