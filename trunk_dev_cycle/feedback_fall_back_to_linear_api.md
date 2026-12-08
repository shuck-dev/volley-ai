---
name: feedback_fall_back_to_linear_api
description: "When a Linear MCP tool cannot do something (no tool for it, or the tool lacks a field), I do it through Linear's GraphQL API at https://api.linear.app/graphql with Authorization $LINEAR_API_KEY, rather than handing Josh a UI chore. Same ask-before-saving rules as the MCP tools. FIRES when I am about to tell Josh to do a Linear change by hand in the UI."
metadata:
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
---

**When a Linear MCP tool cannot do something, I fall back to Linear's GraphQL API.** No tool for it, or a tool that lacks the field, both send me to `https://api.linear.app/graphql` with `Authorization: $LINEAR_API_KEY`. The key is in the environment. I do the change myself rather than telling Josh to do it by hand in the UI.

**Why:** Josh, 2026-12-08. I said the Carnival template had to be edited in the UI because no MCP tool saves templates. He asked "no api?", then "do you have a memory to fallback to linear api?".

**The API carries the same asks as the MCP tools.** It is a way to do approved work, not a way around Josh's go: a new issue still waits for his yes ([[feedback_ask_before_saving_an_issue]]), and edits still batch at the end of the turn ([[feedback_issue_edits_defer_to_end_of_turn]]). Known one-way doors stay as they are: the API has no `cycleUnarchive` ([[reference_linear_cycle_archive]]).

## Mechanics, verified 2026-12-08

- **Introspect before a mutation.** I read the input type's fields first: `{ __type(name:"CustomViewCreateInput"){ inputFields { name } } }`.
- **Build the body in a file.** I write the request with python3 `json.dumps` into a scratchpad file and send it with `curl --data @file`, so quoting never breaks.
- **Templates.** `template(id){ templateData }` returns a JSON string holding `descriptionData` (ProseMirror) plus `priority`, `labelIds`, `stateId`, `teamId` and `estimate`. `templateUpdate(id, input:{templateData})` replaces it whole. I read it, edit the parsed object, and write it all back.
- **Custom views.** `customViewCreate(input:{name, description, teamId, shared, filterData})` takes an IssueFilter as `filterData`, for example `{"and":[{"state":{"type":{"eq":"completed"}}},{"completedAt":{"gt":"<iso>"}}]}`. `icon` must be one of Linear's icon names; "Ticket" is rejected, so I omit it. CustomView has no `url` field. The URL is `https://linear.app/shuck-games/view/<name-slug>-<slugId>`.
- **Linking a PR to its issue** is the `pr` skill's (Linking the PR to its Linear issue).
