---
name: feedback_playtesting_is_joshs
description: "Behaviour playtests are Josh's, and UI captures are standing-permission. I judge how the game plays only on Josh's go for that run: headless scene runs to judge behaviour, scripted clicks to test flows, exported builds booted to see behaviour and headless smoke boots all wait for it, because a boot writes his real save. A UI capture for screenshots and layout measurement needs no per-run go, provided it runs off his screen on Xvfb with a scratch XDG_DATA_HOME, which `scripts/dev/capture/capture.sh` does. Before showing Josh any UI layout, I capture it and measure alignment with `--query` rather than eyeballing. My other checks are the test suite, gdformat, gdlint, the import, and reading code. FIRES when I am about to launch the game, a scene, or a SceneTree script, type `godot --path .` without `--import`, or show Josh a UI layout."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

Playtesting behaviour is Josh's. I verify with the GUT suite, the linters and formatters, `godot --headless --import` for UIDs and the class cache, and by reading the code path. I do not boot the game or a scene to watch behaviour, and I do not script clicks through the UI to test flows. When a change needs to be played to be judged, I say what to look at and hand it to Josh. UI layout is the exception: I capture it myself.

**Why:** 2026-11-29, during SH-620 (player upgrades) I loaded the venue headless with a SceneTree script and pressed the Upgrades button to check the tree's layout. Josh: "dont game test, that is still for me."

**How to apply:** after a UI or gameplay change, run the suite and linters, then tell Josh what changed and what to look for in play. A doubt that only play can settle is a question for him, not a reason to launch the game. Relates to [[feedback_i_test_what_is_mine]]. The playtest I hand him belongs to his merge-time call. The bot APPROVE fires on the battle and the verifier alone ([[feedback_battle_every_pr_autonomously]]).

**I playtest when Josh says so.** Josh can hand me a playtest; the go covers what it names, one playtest or a whole session, and ends there. Saying I am able to is not the go. Josh, 2026-12-02, after I booted #1313 on "you can playtest, but my call still": "i mean i still tell you when you can playtest".

**UI captures are standing-permission; behaviour playtests are not.** Josh decided it on 2026-12-09. Running the layout capture tool for screenshots and layout measurement needs no per-run go from him, provided it runs off his screen (Xvfb) with a scratch XDG_DATA_HOME so his save is untouched. Playtesting behaviour, judging how the game plays or scripting clicks to test flows, still waits for his go each time. Before I show Josh any UI layout, I capture it and measure alignment with `--query` rather than eyeballing. I run captures through `scripts/dev/capture/capture.sh`, which sets up both guards: [[reference_layout_capture_tool]].

**Runtime checks go through the suite, because a boot writes Josh's save.** Running the project (`godot --headless --path .`, with or without `--quit-after`, a scene, or GodotIQ `run(play)`) loads the real autoloads, and they save on boot into `~/.local/share/godot/app_userdata/Volley!/save_data.json`, rotating its backups. For a runtime check I use `./.ci/run_gut.sh` (its tests write to their own storage), `godot --headless --path . --import`, or a script that loads neither the main scene nor a saving autoload. 2026-12-06: I ran headless boots several times to look for runtime errors; Josh's progress survived, since a boot saves back what it loaded, but all three rolling backups (`save_data.1` to `.3`) ended up identical and his backup history was gone. A headless smoke boot is a playtest too and waits for Josh's go for that run. Josh, 2026-12-06: "only playtest on my go". This replaces the 2026-11-30 smoke-run allowance ("smokes are fine as long as quick and token light").

**When I run the game, it runs on a virtual display.** A capture or a playtest on Josh's go runs on a hidden Xvfb display, never on Josh's screen. I point `XDG_DATA_HOME` at a scratch dir so his save stays untouched. A run on his go outside it looks like this:

    XDG_DATA_HOME=<scratch> xvfb-run -a -s "-screen 0 1920x1080x24" godot --display-driver x11 --rendering-driver opengl3 --path . -s <script.gd>

Xvfb is installed (`xorg-server-xvfb`). It renders at a true 1920x1080 with the GPU. A Hyprland special workspace (`hl.exec_cmd` with `workspace = "special:... silent"`) hides the window, but its frames stop once it is unseen. That holds even with `--disable-vsync` and the X11 driver, so captures hang there. Josh, 2026-12-09: "when you playtest it opens on my screen can you do it on a hidden one".
