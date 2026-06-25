---
name: feedback_skill_frontmatter_no_colons
description: "Colon+space inside an unquoted YAML description value silently drops the skill. OpenCode's skill parser treats colon-space as a key-value separator. Replace with a comma or semicolon."
metadata:
  node_type: memory
  type: feedback
  originSessionId: 750fc386-96f7-4511-a3d3-efe767fb41ba
---

# Colon-space in skill frontmatter drops the skill

OpenCode's skill loader parses the YAML frontmatter of each SKILL.md with a
parser that treats colon followed by space as a key-value separator. If the
description value is unquoted and contains colon-space, the parser interprets
text after the colon as a nested mapping. The parse fails silently and the
skill is not loaded.

The symptom: skill("name") returns "Skill not found" even though the file
exists on disk and the frontmatter looks valid.

Fix: avoid colon-space in unquoted descriptions. Replace with a comma or
semicolon. Or wrap the entire description in double quotes so the YAML parser
treats it as a single string value.

Detection: grep for colon-space in SKILL.md. If the description line shows
more than one match, the second is inside the value and will break parsing.
