---
name: feedback_codenames
description: "Codename rules: from the pool in plugins/codenames.json, fresh and unique per dispatch, in the description, announced, signed, never in titles."
metadata:
  node_type: memory
  parent: feedback_before
  type: feedback
---

Codename rules: from the pool in `plugins/codenames.json`, fresh and unique per dispatch, leading the Agent description, announced in chat, signed in comments, never in titles.

Its leaves:

- [[feedback_unique_codenames_per_session]]: each dispatch gets a fresh codename from the pool, unseen this session.
- [[feedback_sub_agent_codenames]]: agent roles are fixed and codenames rotate per work unit, from the fictional-cast pool.
- [[feedback_codename_in_dispatch]]: the codename leads the Agent tool's description.
- [[feedback_announce_codename_and_role]]: the chat message names the codename and the agent's role.
- [[feedback_gru_codename_in_comments]]: I sign my replies to review comments, given in chat, as **Gru**.
- [[feedback_codename_only_for_agent_authored]]: codenames live in dispatch descriptions, never on commit or PR titles.
