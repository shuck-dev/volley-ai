---
name: feedback_carnival_scope_since_last_release
description: "A Carnival issue's test scope covers everything player-facing since the last release, the latest GitHub release tag (e.g. v0.4.1), not just the current cycle's issues. I build it from the release range of commits, then check each item against current main, since features get replaced or dropped after they land. Once the release is deployed to production and verified there, I move every Completed issue (the Since Last Release view) to Closed with scripts/linear/close_released.py, run with --dry-run first and then without it. A follow-up Carnival issue keeps the original's name, by default with the next number after it. FIRES when I write, name or scope a Carnival issue or a release playtest list, and when a release is verified in prod."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

A Carnival issue's test scope covers everything player-facing since the last release, the latest GitHub release tag (e.g. v0.4.1), not just the current cycle's issues. I build it from the release range of commits, from that tag to main. Then I check each item against current main, since features get replaced or dropped after they land. An item that main no longer has stays off the list. This matches `docs/process/rituals-calendar.md` in the volley repo: the build that goes in is the player-facing work that landed since the previous release.

Corrects (2026-12-14, SH-626): I first scoped Carnival from cycle 19's issues only. Josh: "did you scan everything since last release?" Then I listed the interface bar and the shop catalogue from commit subjects, though both had been removed from main. Josh: "check against main we have no interface bar". A commit subject says what landed, and main says what is still there.

## Naming a follow-up

**A follow-up Carnival issue keeps the original issue's name, by default with the next number after it.** One name keeps the line of issues searchable. Josh, 2026-12-26, asked whether to keep the rule "Carnival follow-up issues keep the original issue's name": "y on both". The number comes from his 2026-04-28 answer about another playtest issue, SH-228 Kyle Patrol: "just ++ on the mission so kyle patrol 2". Applying that number to Carnival is my reading, so a name Josh gives stands.

## Closing the released work

**Once the Carnival's release is deployed to production and verified there, I move every Completed issue to Closed.** Those issues fill the [Since Last Release](https://linear.app/shuck-games/view/since-last-release-b75a77c527c2) view: work that merged but has not shipped. Completed is staging. Closed is prod. The trigger is the release verified in prod, not the release cut. This sweep is the one Closed move I make myself ([[feedback_dispatched_on_dispatch]]). Josh, 2026-12-14: "once carnival deployed and verified in prod, all completed move to closed".

**I run the sweep with the close script.** From the volley-ai root, with `LINEAR_API_KEY` set, I run `python3 -I scripts/linear/close_released.py --dry-run` and read the list of issues it would move. Then I run it without the flag. Corrects: on 2026-12-14 I began closing 64 released issues one `save_issue` call at a time, each needing Josh's approval. Josh: "that makes me approve them one at a time write a script to handle and commit". The script (2256fa5) closed 56 that day after 0.5.0 was verified in prod, with 8 closed earlier by hand ([[feedback_fall_back_to_linear_api]]).
