// Gates writing a PR title or body on a fresh read of the pr skill.
// Ported from pr-skill-gate.sh; label and ready edits carry no prose.

import { Plugin } from "@opencode/plugin"
import { mkdirSync, statSync, writeFileSync } from "node:fs"
import { dirname, join } from "node:path"

const STAMP = join(process.env.XDG_RUNTIME_DIR || "/tmp", "volley-pr-skill.stamp")
const FRESH_MS = 15 * 60 * 1000

function touch(path) {
  mkdirSync(dirname(path), { recursive: true })
  writeFileSync(path, "")
}

function isFresh(path) {
  try {
    return statSync(path).mtimeMs + FRESH_MS > Date.now()
  } catch {
    return false
  }
}

export default Plugin.define({
  id: "pr-skill-gate",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      if (event.tool === "skill") {
        const skill = event.input?.id ?? event.input?.name
        if (skill === "pr") touch(STAMP)
        return
      }

      if (event.tool !== "bash") return
      const cmd = event.input?.command
      if (typeof cmd !== "string" || cmd.length === 0) return

      const creates = /gh\s+pr\s+create(\s|$)/.test(cmd)
      const edits = /gh\s+pr\s+edit[^;&|]*\s(--title|--body|--body-file|-t|-b|-F)(\s|=|$)/.test(cmd)
      if (!creates && !edits) return

      if (isFresh(STAMP)) return

      throw new Error(
        'Writing a PR title or body: load the pr skill first (skill "pr") and write the title and body from it, then retry. A copy read earlier does not count; the skill must load within the last 15 minutes.'
      )
    })
  },
})
