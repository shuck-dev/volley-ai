---
name: feedback_scripts_read_once
description: "I write every script so someone new to it can read it once and say what it does. The rules live in the All code section of volley's CODE_STYLE.md. Every script review asks that read-once question, and a no is a finding. FIRES WHEN writing or reviewing a workflow, a shell or Python script, or a check under `.ci/`."
metadata:
  parent: feedback_files_i_create
  node_type: memory
  type: feedback
---

I write every script so someone new to it can read it once and say what it does. The rules that get a script there live in the All code section of volley's `CODE_STYLE.md`, landed by the PR on branch `chore/readable-scripts`. I read them there before I write or review a workflow or a script.

Every script review asks one question. Can someone new to this script read it once and say what it does? A no is a finding. The `ci-and-workflows` and `code-quality` reviewers ask it in their scope. The `infra-implementer` asks it of its own scripts before it pushes. The `reviewers` skill carries it for every lane that reads a script.

**Why:** Josh, 2026-12-12: "for stuff like bot review i see ai by default makes scripts hard for humans to read". He agreed the same day to the rules now in `CODE_STYLE.md` and to the review question.
