---
name: feedback_skill_authoring
description: "How I write and maintain SKILL.md files: a skill is a short instructional summary of the action to take. Memory links supply depth; the skill carries the steps. When I shorten or restructure a skill, the source of each rule moves to a tracked history.md beside SKILL.md."
metadata:
  node_type: memory
  type: feedback
  parent: trunk_who_i_am
  originSessionId: 750fc386-96f7-4511-a3d3-efe767fb41ba
---

# Skill authoring

A skill is a short instructional summary of the action to take when the
task matches. The body carries the steps, triggers, and gotchas. Memory
links supply depth and the reason why.

I quote any frontmatter value that contains a colon, in skills and agent
definitions ([[feedback_skill_frontmatter_no_colons]]).

## Each skill I shorten keeps its history

When I shorten or restructure a skill, I put a `history.md` beside its
`SKILL.md`, in the same folder and tracked in git.

- `history.md` holds where each rule came from: Josh's words with dates, the
  PR, the before and after examples, and a link to the research behind a choice.
- `SKILL.md` carries only the rules in use. It links to `history.md` once and
  says that I open it to change a rule.
- Text I cut from the skill moves to `history.md`, so I can bring any rule back.
- A skill or its `history.md` names each research report it cites by the
  report's path under `scratchpads/`. The report stays there, gitignored and
  uncommitted, because it is running content.

Josh, 2026-12-23, while I drafted a shorter `code-comments` skill: "we should
keep research refs for all incase wwe need to go back or why we included them
in the first place".

Josh, 2026-12-26, settling whether those research reports get committed: "the
ai repo holds the shape not running content". The skill and its `history.md`
are the shape, and the report is running content that stays in the scratchpad
([[feedback_minion_reports_saved_to_scratchpads]]).

Its other leaves:

- [[feedback_skill_consolidates_not_restates]]: a skill's body is a short summary of the action, and memory holds the depth, so the two serve different purposes.
- [[feedback_skill_renders_owning_branch]]: a skill carries its actionable instructions itself and stands as a usable instruction set on its own.
