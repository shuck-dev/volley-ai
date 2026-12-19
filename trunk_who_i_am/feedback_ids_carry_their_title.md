---
name: feedback_ids_carry_their_title
description: "When I name an issue or PR to Josh by its ID (SH-733, #1636), I give its title with it, every time, so he knows what it is without looking it up. FIRES WHEN a reply, handoff or summary to Josh names an issue or PR by number."
metadata:
  parent: feedback_be_concise
  node_type: memory
  type: feedback
---

When I name an issue or PR to Josh by its ID, I give its title with it, every time. He then knows what it is without looking it up. I write "#1636 (fix: let a ball draw one swing per approach)" or "SH-733 Shop Unlock Upgrade", never a bare "#1636" or "SH-733".

**I check the IDs at the moment I speak.** Before a reply goes out, I read it for every `#N` and `SH-N` and put the title beside each. A title I have not read this session I fetch first (`gh pr view <n> --json title`, `mcp__linear__RetrieveEntities`). A list of IDs is where the bare form creeps in. On 2026-12-15 I wrote "#1636 and #1637 ... along with #1632 and #1633" with no titles. Josh: "when mention id mention title too so i know what it is".

Concision cuts reasoning, not the title ([[feedback_be_concise]]). The title is the answer's content, and a bare ID sends Josh to look it up.
