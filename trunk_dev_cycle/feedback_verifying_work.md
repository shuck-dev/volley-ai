---
name: feedback_verifying_work
description: "Branch: who checks that work is right and how. Reading ground truth after my own commands, the verifier's sync points, behaviour playtests and Rides being Josh's, a Carnival's scope running from the last release tag, and UI captures and Carnival playtests being mine to run. Descend here before claiming something works or reaching to run the game."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Who checks the work, and how I check my own claims. Its leaves:

- [[feedback_verify_state_by_reading_ground_truth]]: after a state-changing command, read the result before reporting it.
- [[feedback_verifier_fires_at_sync_points]]: the verifier runs after every push and before every approve.
- [[feedback_playtesting_is_joshs]]: a behaviour playtest, headless included, waits for Josh's go each run, since a boot writes his real save. A UI capture and a Carnival playtest are standing-permission, off his screen on Xvfb with a scratch save. A session grant has me play every open PR of the session's main feature slices, in the same turn.
- [[reference_layout_capture_tool]]: `capture.sh` screenshots and measures the UI; I capture and `--query` a layout before I show it to Josh.
- [[feedback_ride_definition_and_lifecycle]]: a Ride is Josh playtesting; I support, never drive.
- [[feedback_carnival_scope_since_last_release]]: a Carnival issue's test scope covers everything player-facing since the last release tag, each item checked against current main. Once the release is deployed and verified in prod, I move every Completed issue to Closed.
- [[feedback_runtime_minions_must_abort_on_disconnect]]: the runtime verifier is retired; runtime is Josh's seat.
