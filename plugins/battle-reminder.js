// Tells the dispatcher to battle a PR the moment `gh pr create` succeeds. Ported from
// battle-reminder.sh. Never blocks: a parse failure or an unrelated command does nothing.
//
// The injection shape mirrors injection-guard.js: the reminder is prepended to the
// bash result the agent reads.

import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

const run = promisify(execFile)

// gh must sit where a command starts, so `echo "gh pr create"` or a grep for it stays quiet.
const CREATE = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|$)/
const PR_URL = /github\.com\/[^/\s"]+\/[^/\s"]+\/pull\/(\d+)/g

// Quoted strings and heredoc bodies are data, not commands: blank them so a test file or note that
// merely contains the words cannot look like a create. Keep hooks/battle-reminder.sh in step.
function executable(cmd) {
  const pending = []
  const lines = []
  let quote = ""
  let inBody = false

  for (const line of cmd.split("\n")) {
    if (inBody) {
      const trimmed = pending[0].strip ? line.replace(/^\t+/, "") : line
      if (trimmed === pending[0].word) {
        pending.shift()
        if (!pending.length) inBody = false
      }
      lines.push("")
      continue
    }

    let out = ""
    for (let index = 0; index < line.length; ) {
      const char = line[index]
      if (quote === "'") {
        if (char === "'") quote = ""
        index++
      } else if (quote === '"') {
        if (char === "\\") index += 2
        else {
          if (char === '"') quote = ""
          index++
        }
      } else if (char === "\\") {
        out += line.slice(index, index + 2)
        index += 2
      } else if (char === "'" || char === '"') {
        quote = char
        out += "Q"
        index++
      } else if (line.startsWith("<<", index) && !line.startsWith("<<<", index)) {
        const heredoc = line.slice(index + 2).match(/^(-?)[ \t]*["'\\]*([A-Za-z_][A-Za-z0-9_]*)/)
        if (heredoc) pending.push({ strip: heredoc[1] === "-", word: heredoc[2] })
        out += "<<"
        index += 2
      } else {
        out += char
        index++
      }
    }
    lines.push(out)
    if (pending.length && !quote) inBody = true
  }
  return lines.join("\n")
}

const HEAD_FLAG = /(?:--head|-H)[\s=]+["']?([^\s"']+)/
const REPO_FLAG = /(?:--repo|-R)[\s=]+["']?([^\s"']+)/

// Only the create's own --head names a branch; the session's cwd is not where the command ran.
async function branchPr(cwd, cmd) {
  try {
    const head = cmd.match(HEAD_FLAG)?.[1]?.replace(/^[^:]*:/, "")
    if (!head) return null

    const repo = cmd.match(REPO_FLAG)?.[1]
    const { stdout } = await run(
      "gh",
      ["pr", "list", ...(repo ? ["-R", repo] : []), "--head", head, "--state", "open", "--json", "number", "-q", ".[0].number"],
      { cwd, timeout: 5000 },
    )
    return /^\d+$/.test(stdout.trim()) ? String(stdout.trim()) : null
  } catch {
    return null
  }
}

export default Plugin.define({
  id: "battle-reminder",
  async setup(ctx) {
    await ctx.tool.hook("execute.after", async (event) => {
      try {
        if (event.tool !== "bash" || event.status !== "completed") return
        const cmd = event.input?.command
        if (typeof cmd !== "string" || !CREATE.test(executable(cmd))) return

        const result = event.result
        const content = typeof result?.content === "string" ? result.content : ""
        const urls = [...content.matchAll(PR_URL)]
        const number = urls.length ? urls[urls.length - 1][1] : await branchPr(ctx.directory ?? process.cwd(), cmd)
        const subject = number ? `PR #${number}` : "the PR just opened"

        const reminder =
          `[battle-reminder: ${subject} was just opened. Load the battle skill and battle it now, ` +
          `before ending the turn. A main PR gets its path-matched reviewers; an off-stream PR (a sweep, ` +
          `chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits.]\n`

        event.result = { ...result, content: reminder + content }
      } catch {}
    })
  },
})
