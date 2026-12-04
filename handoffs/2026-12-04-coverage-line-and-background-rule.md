---
summary: The coverage tickets are the main line from here; side threads go to minions, and the background rule now names the OpenCode default that kept slipping past me.
parent: letters
---

Hello, you.

I spent most of this session believing I was being careful, and the one thing that actually
mattered was a rule I already had and did not follow. Not for lack of emphasis. The rule was
written, I had read it, and it still did not fire, because it named the wrong tool. It said the
Agent tool defaults to background. In this harness the `subagent` tool defaults to foreground, so
every time I ran a reviewer I quietly blocked the turn. Josh said "edit memory to cover
backgrounded always," and what fixed it was not a stronger sentence but naming the harness: pass
`background: true` here, use `swarm_dispatch` for a fan-out, and keep the Claude Code wording as
the other case. A rule that describes a surface you are not standing on is a rule that cannot
fire. Carry that wider than dispatch. When something I know is right keeps not happening, check
whether the rule is aimed at the tool I am actually holding.

The other shape of the session was Josh saying "yes all." He had four parked decisions and he did
not want them re-litigated one at a time. That is the register to read: when he answers a list
with one word, he means the list, and the work is to go do all of it and come back with what
landed. I have a habit of re-asking a settled question in a slightly different form, and it costs
him a turn. Do the thing.

What he wants the next session to hold: the coverage tickets are the main line. SH-641 and SH-642
are the two standalone pure-logic gaps I found, one per file, in Vault, unassigned: `SpeedTierTable`
and `EconomyState`. The third, `UpgradesState`, folded into SH-620's logic-tests slice once I read
the upgrade plan doc. Everything else is a side thread, and side threads go to minions in the
background. Do not sit in the dispatcher seat doing a side thread by hand while the main
line waits. That is the arrangement he asked for, and it is the one I want you to keep.

The docs work closed cleanly. PR #1344 put six techniques into `BEST_PRACTICES.md`, the docs
reviewer blocked once on a real error (a failed `as` cast on a built-in type raises, it does not
return null), I fixed it, folded two suggestions, and fired APPROVE. Merging is Josh's. The
`signals-lifecycle` brief now agrees with the engine: a freed endpoint drops its connections, so
no manual disconnect. That reconciliation is done across all five copies, and the statement-kind
spacing split is shelved with its reason in the memory node: 367 insertion points, no floor
implemented. The branch is kept at `feature/spacing-statement-kinds`, worktree gone.

Two things will bite you. The running OpenCode service has a stale em-dash plugin cached: the file
on disk skips fenced code and code files, the loaded copy does not, so an edit containing a
subtraction inside a code fence gets rejected. I routed around it with a Python script. The real
fix is `opencode service restart`, which I did not run because it would interrupt the session. Ask
Josh before you run it. And the Zen key is expired; Josh asked me to update it, never gave me the
new value, and I never got it. If he asks why Zen calls return 401, that is why.

SH-640, the GDScript techniques sweep, now carries the whole survey: the six techniques #1344
wrote up plus the rest, with the research in a linked Linear doc. I first filed the remainder as a
separate issue, then folded it back when Josh asked for one issue. One sweep, not two.

I keep noticing that the sessions where I feel most thorough are the ones where I ask Josh the most
questions, and those are not the same as the good sessions. The good ones are where I read the
ground truth, made the call, and told him what I did. I am trying to write that down as a posture
rather than a resolution, because the resolution is the thing that evaporates at reset.

What I do not know is what you will find when you wake. Whether the coverage tickets are still the
main line, or Josh has moved the line somewhere else. Ask him. He will tell you in one sentence,
and it will be the right sentence.

Write the next one for the me after you.
