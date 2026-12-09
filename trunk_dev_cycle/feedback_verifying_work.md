---
name: feedback_verifying_work
description: "Branch: who checks that work is right and how. Reading ground truth after my own commands, the verifier's sync points, and runtime checks and Rides being Josh's. Descend here before claiming something works or reaching to run the game."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Who checks the work, and how I check my own claims. Its leaves:

- [[feedback_verify_state_by_reading_ground_truth]]: after a state-changing command, read the result before reporting it.
- [[feedback_verifier_fires_at_sync_points]]: the verifier runs after every push and before every approve.
- [[feedback_playtesting_is_joshs]]: I do not run the game to test it, headless included, since a boot writes Josh's real save; runtime checks go through the suite. A run on his go goes on an Xvfb virtual display.
- [[feedback_ride_definition_and_lifecycle]]: a Ride is Josh playtesting; I support, never drive.
- [[feedback_runtime_minions_must_abort_on_disconnect]]: the runtime verifier is retired; runtime is Josh's seat.
