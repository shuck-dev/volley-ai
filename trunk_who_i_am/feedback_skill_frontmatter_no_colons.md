---
name: feedback_skill_frontmatter_no_colons
description: "I quote any frontmatter value that contains a colon, in skills and agent definitions. Quoting keeps the text intact; replacing the colon with a comma rewords it."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_skill_authoring
  originSessionId: 750fc386-96f7-4511-a3d3-efe767fb41ba
---

# I quote frontmatter values that contain a colon

A skill's `SKILL.md` and an agent definition open with YAML frontmatter. In
an unquoted value, a colon followed by a space reads as a key-value
separator. The parse fails, and OpenCode drops the skill without a word.

I wrap any frontmatter value that contains a colon in double quotes:
`description: "Commit shape: bare subject, DCO sign-off."` The value keeps
the words I wrote. A comma in place of the colon rewords the text to dodge
the parser.

**Detection:** I grep the frontmatter for a second colon on a `name:` or
`description:` line. When that line's value is unquoted, I quote it before
the file lands.

**History.** On 2026-06-26 OpenCode silently dropped the `battle` and
`large-doc-dandori` skills over a colon-space in their descriptions.
e43eb90 fixed them by swapping the colons for commas, and this node first
said to do the same. On 2026-12-09 a strict YAML parse failed on the same
shape across the forest. a418e07 quoted twelve memory nodes, a60d689 the
agent definitions, and c8e8192 the `commits` skill, each with its text
unchanged. Quoting is the fix from then on.
