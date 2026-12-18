// Gates writing a .gd, .tscn, .gdshader or .gdshaderinc file on a fresh read of the code-style skill, ported from code-style-skill-gate.sh.
// A read of the skill's file stamps too.

import { Plugin } from "@opencode/plugin"
import { mkdirSync, statSync, writeFileSync } from "node:fs"
import { join } from "node:path"

const STAMP_DIRECTORY = join(process.env.XDG_RUNTIME_DIR || "/tmp", "volley-code-style-skill")
const FRESH_MS = 60 * 60 * 1000

function stampPath(event) {
  return join(STAMP_DIRECTORY, `${event.sessionID ?? "shared"}.stamp`)
}

function touch(path) {
  mkdirSync(STAMP_DIRECTORY, { recursive: true })
  writeFileSync(path, "")
}

function isFresh(path) {
  try {
    return statSync(path).mtimeMs + FRESH_MS > Date.now()
  } catch {
    return false
  }
}

function filePath(event) {
  return String(event.input?.path ?? event.input?.filePath ?? "")
}

export default Plugin.define({
  id: "code-style-skill-gate",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool === "skill") {
        const skill = event.input?.id ?? event.input?.name

        if (skill === "code-style") touch(stampPath(event))
        return
      }

      if (event.tool === "read") {
        if (filePath(event).endsWith("/code-style/SKILL.md")) touch(stampPath(event))
        return
      }

      if (event.tool !== "edit" && event.tool !== "write") return
      if (!/\.(gd|tscn|gdshader|gdshaderinc)$/.test(filePath(event))) return

      if (isFresh(stampPath(event))) return

      throw new Error(
        'Writing a .gd, .tscn, .gdshader or .gdshaderinc file: load the code-style skill first (skill "code-style", or read skills/code-style/SKILL.md), read the BEST_PRACTICES.md and CODE_STYLE.md it points to, then retry. A copy read earlier does not count; the skill must load within the last hour.'
      )
    })
  },
})
