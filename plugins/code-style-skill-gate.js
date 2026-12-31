// Gates code writes on fresh skill loads, ported from code-style-skill-gate.sh.
// A read of a skill's file stamps too.

import { Plugin } from "@opencode/plugin"
import { mkdirSync, statSync, writeFileSync } from "node:fs"
import { join } from "node:path"

const STAMP_DIRECTORY = join(process.env.XDG_RUNTIME_DIR || "/tmp", "volley-code-style-skill")
const FRESH_MS = 60 * 60 * 1000
const SKILLS = ["code-style", "code-comments"]
const SKILLS_DIRECTORY = "/home/josh/gamedev/volley-ai/skills"

function stampPath(event, skill) {
  const session = event.sessionID ?? "shared"

  return join(STAMP_DIRECTORY, `${session}.${skill}.stamp`)
}

function touch(path) {
  // A failed stamp must not fail the skill load.
  try {
    mkdirSync(STAMP_DIRECTORY, { recursive: true })
    writeFileSync(path, "")
  } catch {}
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

function neededSkills(path) {
  if (/\.(gd|gdshader|gdshaderinc)$/.test(path)) return SKILLS

  // A scene holds no comments.
  if (path.endsWith(".tscn")) return ["code-style"]

  return []
}

function refusal(path, missing) {
  const extension = path.split(".").pop()
  const names = missing.map((skill) => `"${skill}"`).join(" and ")
  const paths = missing.map((skill) => `${SKILLS_DIRECTORY}/${skill}/SKILL.md`).join(" and ")
  const documents = missing.includes("code-style")
    ? ", read the BEST_PRACTICES.md and CODE_STYLE.md that code-style points to"
    : ""

  return `Writing a .${extension} file: first load ${names} (skill tool, or read ${paths})${documents}, then retry. A copy read earlier does not count; each skill must load within the last hour.`
}

export default Plugin.define({
  id: "code-style-skill-gate",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool === "skill") {
        const skill = event.input?.id ?? event.input?.name

        if (SKILLS.includes(skill)) touch(stampPath(event, skill))
        return
      }

      if (event.tool === "read") {
        const skill = SKILLS.find((name) => filePath(event).endsWith(`/${name}/SKILL.md`))

        if (skill) touch(stampPath(event, skill))
        return
      }

      if (event.tool !== "edit" && event.tool !== "write") return

      const path = filePath(event)
      const missing = neededSkills(path).filter((skill) => !isFresh(stampPath(event, skill)))

      if (missing.length > 0) throw new Error(refusal(path, missing))
    })
  },
})
