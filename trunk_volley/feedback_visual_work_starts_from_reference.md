---
name: feedback_visual_work_starts_from_reference
description: "Visual work (art, VFX, animation, UI look) starts from a reference: real footage, a game that does it well, or a VFX breakdown, gathered and agreed with Josh before I build. I build to the reference, not to my description-level idea of the thing, and I judge motion from a frame strip across the effect, not a single still. Before I draw, I shrink the reference to the size the art ships at and match its proportions there. Frame captures and contact sheets are for checking my own work. Josh judges visual and motion work by playing the game himself. When a variant is ready, I tell him in chat what to switch on and what to try in the game, with no GIF. A PR that changes anything the player sees in the game still carries an image of the change in its artifact, a GIF when the change animates (the pr skill's pictures.md). FIRES when a unit needs anything the player sees, before the first shape, particle or keyframe, when I have a reference and am about to draw from it, and when a visual variant is ready to hand over."
metadata:
  parent: project_art_and_audio_assets
  node_type: memory
  type: feedback
---

Visual work starts from a reference. Before I build art, VFX, animation or a UI look, I gather references: real footage of the phenomenon, a game that does it well, or a VFX breakdown. I show them to Josh and we agree on one before I build. When the thing has more than one kind (a grinding spark or an electrical one, a puff of dust or a spray of grit), I ask which kind it is as part of that step.

I build to the reference, not to my description-level idea of the thing. I compare my result against the reference side by side, feature by feature: shape, count, spread, colour over life, timing.

I measure the reference at the final size. Before I draw, I shrink the reference to the size the art ships at and match its proportions there. Notes taken from a reference are still my description of it, so drawing from them is drawing from my head.

I judge motion from a frame strip. A still catches one instant of an effect that lives across many frames. So I capture a strip of frames across the effect's whole life and read it against the reference's motion.

Frame captures and contact sheets are for me. I use them to check my own work before I hand it over. Josh judges visual and motion work by playing the game himself. When a variant is ready, I hand it over in chat by telling him what to switch on (a dev menu toggle, say) and what to try in the game, with no GIF ([[feedback_playtesting_is_joshs]]). The PR is a separate surface: a PR that changes anything the player sees in the game carries an image of the change in its artifact, and a GIF of the motion when the change animates. That image serves his read of the PR, beside his playtest ([[feedback_pr_description_brevity]]). Josh, 2026-12-15: "new rule, when making a ui change put an image in the pr", then "for animations you could do a gif".

2026-12-10, while I tuned the knob's spark and lighting on #1493, I kept building GIFs and side-by-side comparison GIFs for Josh from the capture tool's frames. Josh: "you dont need to make gifs for me i can play the game".

**Why:** my sense of visual phenomena is descriptive, not seen. Unreferenced, I default to symbols: the icon of a spark rather than what sparks do. My confidence in a picture I composed from words is coherence, not accuracy ([[feedback_self_judgment_is_coherence_not_accuracy]]). The reference is the external source I check against.

2026-12-10, on the feeder dial (branch `feature/1419-feeder-dial`), I built the knob's refusal spark twice from my own mental picture: first a symmetric sunburst, then a clump of square specks. I also chose its kind, grinding rather than electrical, without asking. Josh: "i feel like you dont have a good understanding of visual phenomina", then "we usually make by reference so maybe start doing that?".

2026-12-29 and 30, on the Pluck glove cursor (branch `feature/1478-pluck-glove-cursor`), I drew about a dozen versions of a hand. I skipped the reference at first. Then I found a hand drawing at the right angle, took notes from it and drew from my head again. Josh: "maybe go look at 360 pics of hand to get better idea", then "dont you see the difference?". Shrinking the reference to our own pixel grid and matching its proportions fixed the shape. Later he caught the proportions on another pose: "have we considered palm too big fingers too small?". On 2026-12-30 I asked him whether to add "measure the reference at final size" to this rule, and he answered "yyy".

**How to apply:** the `dandori` skill's "Name the art" step points here, so the reference is gathered while the unit is planned. Placeholder art follows [[project_temporary_art]] for its files. Its look still starts from a reference. The art bible and mood boards in volley's `docs/process/art/` are the project's standing references for tone and palette.
