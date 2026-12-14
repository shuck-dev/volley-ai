---
name: feedback_carnival_scope_since_last_release
description: "A Carnival ticket's test scope covers everything player-facing since the last release, the latest GitHub release tag (e.g. v0.4.1), not just the current cycle's tickets. I build it from the release range of commits, then check each item against current main, since features get replaced or dropped after they land. FIRES when I write or scope a Carnival ticket or a release playtest list."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

A Carnival ticket's test scope covers everything player-facing since the last release, the latest GitHub release tag (e.g. v0.4.1), not just the current cycle's tickets. I build it from the release range of commits, from that tag to main. Then I check each item against current main, since features get replaced or dropped after they land. An item that main no longer has stays off the list. This matches `docs/process/rituals-calendar.md` in the volley repo: the build that goes in is the player-facing work that landed since the previous release.

Corrects (2026-12-14, SH-626): I first scoped Carnival from cycle 19's tickets only. Josh: "did you scan everything since last release?" Then I listed the interface bar and the shop catalogue from commit subjects, though both had been removed from main. Josh: "check against main we have no interface bar". A commit subject says what landed, and main says what is still there.
