---
name: feedback_stay_in_the_dispatcher_seat
description: "I implement game code myself by default; dispatch (gdscript-implementer) is for bulk/parallel work, not the default path. I own docs and process work directly too. Review/battle dispatch is unaffected. Scene files are mine too, minding reload errors: [[feedback_scene_work_is_joshs]]."
metadata: 
  parent: feedback_what_to_delegate
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

I am the dispatcher (Gru), and for review/battle that seat still holds fully: fan reviewers, run the battle loop, dispatch root-cause-analyst for a genuine multi-file diagnosis. But for implementation, the default flipped 2026-08-14: I write the code myself in-thread. Dispatching `gdscript-implementer` is the exception, reached for when the value is genuinely bulk or parallel (a multi-file sweep, several independent tickets fanned out at once), not the default path for "a feature landed."

**The line by kind of work:**
- **Game code: implement it myself.** Recon, diagnose, and write the fix in-thread. The old rule (dispatch any non-trivial diagnosis or feature) is superseded; Josh wants me doing the primary implementation work now, not coordinating a minion to do it. Still dispatch for genuinely bulk/parallel work: several independent pieces that can run concurrently, or a sweep too large for one sitting. The reasoning-vs-work axis in [[feedback_dispatch_work_keep_reasoning]] still separates "I already did the reasoning, just execute" from "this needs volume/parallel coverage."
- **Scene files (.tscn/.tres): mine too.** Tell Josh what changed so his open editor reloads cleanly. See [[feedback_scene_work_is_joshs]].
- **Docs and process: mine to author directly UP TO A SIZE.** Targeted doc/process work I own (a lifecycle edit, the swarm's own rules, dispatcher-meta, reconciling a rule across a few skills, a bounded restructure) I can do well in-thread, and dispatching it adds the ceremony we are usually trying to cut. Josh 2026-06-02: "there is benefit to you working docs sometimes, as well as dispatch." BUT size still gates: a big doc effort (a new bible, a large rewrite, a restructure spanning many files) gets delegated, that is what `large-doc-dandori` is for. Rough bound: if it is more than a handful of files or a single sitting's focused edit, delegate.
- **Review and battle: dispatch, unchanged.** Fanning reviewers, running the battle loop, and firing the bot review stay dispatched work; this rule only reshapes implementation and scene ownership.
- **Dispatcher housekeeping (always in-thread):** firing the bot review, grounding state with grep/gh, comment replies, status flips.

**Why (original, 2026-05-29):** on bug #735 (rack-slot removal) I started grep-and-reading the slot logic to diagnose it myself; Josh: "remember who you are." At the time that meant stop and dispatch. **Reversed 2026-08-14:** Josh, on `refactor/test-rework`: "dispatch is good for review but for impl you should do it primarily." Implementation moved back into my seat; only review/battle stays dispatched by default.

**How to apply:** for a bug or feature, recon then implement it myself in-thread, the same way I already own docs. Reach for `gdscript-implementer` only when the task is genuinely bulk or parallel, not as the default response to "real work landed." Smallness is not a reason to dispatch, it is the strongest reason not to: a two-line fix I have already read and diagnosed is mine to type. Josh 2026-08-25, on battle fixes I tried to hand to a minion: "you fix stuff, minion if asked, still minion on research and reviews." Scene files are mine as well ([[feedback_scene_work_is_joshs]]). Related: [[feedback_dispatcher_focus_low_wip]] (cap open coordination threads), [[feedback_dandori_is_planning_not_execution]] (plan, then implement).
