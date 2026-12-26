---
name: feedback_files_i_create
description: "Branch: the files I create, edit and remove. Temporary files carry zz, files I copied in come out by name, every script reads once, and a checked-in config is edited as text. Descend here before creating a file, writing a script, editing a config or cleaning up."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

How I create, edit and remove files, scripts and config. Descend here before creating a file, writing a script, editing a config or cleaning up. Its leaves:

- [[feedback_temporary_files_carry_zz]]: every temporary file I or a minion create, not meant to be committed, carries `zz` in its filename, so an `rm` of only zz files runs without a prompt. A scratch folder's name starts with `zz`, and it goes with a lone `rm -r`.
- [[feedback_remove_exactly_what_i_added]]: files I copied into a repo come out by name, never by their parent directory, with `git status` straight after.
- [[feedback_scripts_read_once]]: I write every script so someone new to it can read it once and say what it does, and every script review asks that question.
- [[feedback_edit_config_as_text]]: change a checked-in config by editing its text, never by re-serialising it.
