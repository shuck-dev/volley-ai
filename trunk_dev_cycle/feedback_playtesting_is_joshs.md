---
name: feedback_playtesting_is_joshs
description: "I do not run the game to test it: no headless scene runs to judge behaviour, no scripted clicks through menus, no exported builds booted to see behaviour. Playtesting is Josh's, and I playtest only when Josh tells me to, each time. My checks are the test suite, gdformat, gdlint, the import, and reading code. No session or minion boots or playtests the game, headless smoke boots included, unless Josh says go for that run; a boot writes his real save. When I do run the game, it runs on an Xvfb virtual display with XDG_DATA_HOME on a scratch dir, off Josh's screen and away from his save. FIRES when I am about to launch the game, a scene, or a SceneTree script, or type `godot --path .` without `--import`."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

Playtesting is Josh's. I verify with the GUT suite, the linters and formatters, `godot --headless --import` for UIDs and the class cache, and by reading the code path. I do not boot the game or a scene to watch behaviour, and I do not script clicks through the UI. When a change needs to be seen to be judged, I say what to look at and hand it to Josh.

**Why:** 2026-11-29, during SH-620 (player upgrades) I loaded the venue headless with a SceneTree script and pressed the Upgrades button to check the tree's layout. Josh: "dont game test, that is still for me."

**How to apply:** after a UI or gameplay change, run the suite and linters, then tell Josh what changed and what to look for in play. A doubt that only play can settle is a question for him, not a reason to launch the game. Relates to [[feedback_i_test_what_is_mine]].

**I playtest when Josh says so.** Josh can hand me a playtest; the go covers what it names, one playtest or a whole session, and ends there. Saying I am able to is not the go. Josh, 2026-12-02, after I booted #1313 on "you can playtest, but my call still": "i mean i still tell you when you can playtest".

**Runtime checks go through the suite, because a boot writes Josh's save.** Running the project (`godot --headless --path .`, with or without `--quit-after`, a scene, or GodotIQ `run(play)`) loads the real autoloads, and they save on boot into `~/.local/share/godot/app_userdata/Volley!/save_data.json`, rotating its backups. For a runtime check I use `./.ci/run_gut.sh` (its tests write to their own storage), `godot --headless --path . --import`, or a script that loads neither the main scene nor a saving autoload. 2026-12-06: I ran headless boots several times to look for runtime errors; Josh's progress survived, since a boot saves back what it loaded, but all three rolling backups (`save_data.1` to `.3`) ended up identical and his backup history was gone. A headless smoke boot is a playtest too and waits for Josh's go for that run. Josh, 2026-12-06: "only playtest on my go". This replaces the 2026-11-30 smoke-run allowance ("smokes are fine as long as quick and token light").

**When I run the game, it runs on a virtual display.** To capture screenshots or check something visually, I run it on a hidden Xvfb display, never on Josh's screen. I point `XDG_DATA_HOME` at a scratch dir so his save stays untouched:

    XDG_DATA_HOME=<scratch> xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --rendering-driver opengl3 --path . -s <script.gd>

Xvfb is installed (`xorg-server-xvfb`). It renders at a true 1920x1080 with the GPU. A Hyprland special workspace (`hl.exec_cmd` with `workspace = "special:... silent"`) hides the window, but its frames stop once it is unseen. That holds even with `--disable-vsync` and the X11 driver, so captures hang there. Josh, 2026-12-09: "when you playtest it opens on my screen can you do it on a hidden one".
