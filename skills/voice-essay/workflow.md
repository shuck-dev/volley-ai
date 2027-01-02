# How we make an essay

A battle's reviewers know the change and ask whether it is right. A blind reader knows nothing and is asked whether they would read on.

1. **Agree the scope with Josh first:** what the reader should come away knowing, how much ground it covers and roughly how long it is.
2. **Research before the plan.** `researcher` minions, split by period or subject, give one report each, which I save to `scratchpads/research/`. Each finds people at a moment, in their own words, and says what could not be confirmed.
3. **Plan as a table:** one row per part, with its job and the person who carries it. Josh sees it before any prose is written.
4. **Write it whole,** on a draft PR, from [SKILL.md](SKILL.md).
5. **Blind read.** I send a new `general-purpose` minion each time, because a reader who has seen a draft is not blind. It gets the essay's path, nothing about earlier drafts or what anyone thought of them, and word not to look at git, the PR or the notes. It reads once and writes down where it stopped, what it enjoyed, what it thinks the thread is and whether it would read on. Only then does it open SKILL.md and judge by it. I compare its thread with mine.
6. **Fact check, at the same time, by someone else.** A `researcher` takes each thing that happens in a sentence as a claim: sourced, true from elsewhere, a fair reading or invented. The same one can be resumed for lines that changed.
7. **Fix both reports in one revision.** Then Josh reads.
8. **Josh's notes come line by line.** I fix the line he quotes, look for the same fault elsewhere and check the facts of anything new. A line needs no new blind read.
9. **Blind read again** after a change of structure or thread.
10. **Then it ends like any docs PR.** When the whole essay is written, it gets one `docs-and-writing` pass, the verifier and the bot review (`battle`).
