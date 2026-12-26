---
name: reference_godot_uid_alphabet
description: "A Godot UID uses the 34-character alphabet a to y and 0 to 8, and its value fits a signed 64-bit int (13 characters at most, up to uid://d4n4ub6itg400), per core/io/resource_uid.cpp:51-53. I generate a hand-written UID by encoding a random 62-bit int in that alphabet. The code-style skill carries the rule and the godot-scene reviewer checks it. FIRES WHEN I am about to write a uid:// into a .tscn, .tres or .uid file by hand."
metadata:
  parent: project_scene_authoring
  node_type: memory
  type: reference
  verified: 2026-12-26
---

**A hand-written UID uses Godot's alphabet and fits a signed 64-bit int.** The alphabet is `a` to `y` and `0` to `8`, 34 characters. The value is 13 characters at most and no higher than `uid://d4n4ub6itg400` (`0x7FFFFFFFFFFFFFFF`). Source: `/home/josh/gamedev/godot/core/io/resource_uid.cpp:51-53`, where the comment at lines 42-43 explains that an off-by-one keeps `z` and `9` out (GH-83843).

**I generate one by encoding a random 62-bit int in that alphabet.** This prints a valid UID:

    python3 -c 'import secrets;a="abcdefghijklmnopqrstuvwxy012345678";n=secrets.randbits(62);t="";exec("while n:\n t=a[n%34]+t\n n//=34");print("uid://"+t)'
**Why:** 2026-12-08, on PR #1451 I hand-wrote three UIDs by picking random `a` to `z` and `0` to `9` characters, for `catalog_menu.tscn` and `placeholder_crate.tscn` and `.tres`. Each held a `z` or a `9`. Godot fell back to the path and the editor kept regenerating them. The godot-scene reviewer called them valid. Josh: "make note".
