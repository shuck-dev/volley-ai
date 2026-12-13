// Gates creating a new memory node on a fresh scan, ported from memory-scan-gate.sh.
// Edits to existing nodes pass.

import { Plugin } from "@opencode/plugin"
import { existsSync, statSync } from "node:fs"
import { join } from "node:path"

const STAMP = join(process.env.XDG_RUNTIME_DIR || "/tmp", "volley-memory-scan.stamp")
const FRESH_MS = 15 * 60 * 1000
const MEMORY_ROOTS = [
  "/home/josh/gamedev/volley-ai/trunk_",
  "/home/josh/.claude/projects/-home-josh-gamedev-volley/memory/",
]

function isFresh(path) {
  try {
    return statSync(path).mtimeMs + FRESH_MS > Date.now()
  } catch {
    return false
  }
}

export default Plugin.define({
  id: "memory-scan-gate",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "write") return
      const path = event.input?.path ?? event.input?.filePath

      if (typeof path !== "string" || !path.endsWith(".md")) return
      if (!MEMORY_ROOTS.some((root) => path.startsWith(root))) return
      if (existsSync(path)) return
      if (isFresh(STAMP)) return

      throw new Error(
        "New memory node: volley-ai updates go to the memory-keeper minion, which loads the reconcile skill. If you are memory-keeper, scan first. Run /home/josh/gamedev/volley-ai/scripts/memory/scan.sh <keywords> (it greps bodies too), extend an existing node if one covers the rule, and only then create a new one."
      )
    })
  },
})
