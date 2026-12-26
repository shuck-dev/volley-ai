---
name: project_capture_grows_into_prod_playtest
description: "The capture tool's scenarios grow into a playtest option that ships in production builds. Today the tool and its scenario staging live under `scripts/dev/capture/`, which every release export preset strips (`scripts/dev/*, scenes/dev/*`; only WebDev keeps them). When I work on the capture tool or its scenarios, I keep the shippable part (scenario data, staging) free of dev-only dependencies. When the prod playtest option is built, that code moves out of `scripts/dev/` and `scenes/dev/`, or the export strips it. FIRES when I touch `scripts/dev/capture/`, a capture scenario, or the export presets."
metadata:
  parent: reference_layout_capture_tool
  node_type: memory
  type: project
  verified: 2026-12-26
---

The capture scenarios become a playtest option shipped in production builds. Josh, 2026-12-23, reviewing PR #1767 (refactor: declare each capture scenario in one place, all under scripts/dev/capture/): "we should keep in mind this will be developed into a prod playtest option".

Today the capture tool and its scenario staging sit under `scripts/dev/capture/`. Every release preset in volley's `export_presets.cfg` (WebThreaded, WebNoThreads, Linux, Windows, macOS) carries `scripts/dev/*, scenes/dev/*` in its `exclude_filter`. Only the WebDev preset keeps them.

**Why:** a scenario that leans on dev-only code cannot ship. The playtest option needs the scenario data and the staging that sets a scenario up, and both have to survive the release export.

**How to apply:**
- When I work on the capture tool or its scenarios, I keep the shippable part (scenario data, staging) free of dev-only dependencies, so it can move out of `scripts/dev/` later.
- When the prod playtest option is built, its code moves out of `scripts/dev/` and `scenes/dev/`. Code left there is stripped by every release export.
