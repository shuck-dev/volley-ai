# Making an essay

A battle's reviewers know the change and ask whether it is right. A blind reader knows nothing and says whether they would read on.

1. **Agree the scope with Josh first, from what Volley needs to learn.** I name the Volley decisions prior art could help with, and cover only what bears on them. We settle what the reader comes away knowing and the rough length. The essay leaves Volley out, and I tell Josh separately what it means for Volley. The cursor essay was first too thin, then planned too grand, because its scope was never agreed.
2. **Research before the plan.** One `researcher` per period or subject, each report saved to `scratchpads/research/`. Each finds people at a moment, in their own words, and says what could not be confirmed.
3. **Plan as a table:** one row per part, with what it adds to the thread and who carries it. I cut a part that only describes another example. Josh sees it before any prose.
4. **Write it whole,** on a draft PR, from [SKILL.md](SKILL.md). Before drafting I reread SKILL.md and the two originals, and before Josh sees a draft I check it against them. SKILL.md wins where they differ. The originals are `git -C /home/josh/gamedev/volley show 2ee37a93^:ai/STYLE.md` and `git -C /home/josh/gamedev/volley-ai show 4b11249^:skills/voice/SKILL.md`.
5. **Blind read.** A new `general-purpose` minion each time, because one who has seen a draft is not blind. It gets the path, nothing about earlier drafts or opinions of them, and word not to open git, the PR or the notes. It reads once and writes down where it stopped, what it enjoyed, what it thinks the thread is and whether it would read on. Only then does it judge by SKILL.md. I compare its thread with mine.
6. **Fact check alongside, by someone else.** A `researcher` takes each thing that happens in a sentence as a claim: sourced, true from elsewhere, a fair reading or invented. It can be resumed for changed lines.
7. **Fix both reports in one revision.** Then Josh reads.
8. **Josh's notes come line by line.** I fix the line he quotes, look for the same fault elsewhere and check any new facts. I check each new draft against every line he has already rejected, listed in [history.md](history.md). No new blind read.
9. **Blind read again** after a change of structure or thread.
10. **Once whole, it ends like any docs PR:** one `docs-and-writing` pass, the verifier and the bot review (`battle`).
