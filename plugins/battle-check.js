// Re-prompts once when a PR opened this session has no reviewer dispatched against it.
// Ported from battle-check.sh, it observes the create and the dispatch on the tool hooks instead of the Claude transcript.
// The dispatch tool names and the bash result shape should be confirmed on a live session before trusting it.

import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { Plugin } from "@opencode/plugin"

import { promptAsPlugin } from "./lib/plugin-prompt.js"

const run = promisify(execFile)

const REVIEWERS = new Set([
  "code-quality",
  "architecture",
  "gdscript-conventions",
  "signals-lifecycle",
  "save-format-warden",
  "test-coverage",
  "godot-scene",
  "asset-pipeline",
  "ci-and-workflows",
  "docs-and-writing",
  "copy-reviewer",
  "devils-advocate",
  "repetition-reviewer",
])
const CREATE = /gh\s+pr\s+create/
const LOOKUP_TIMEOUT_MS = 5000
const PR_URL = /github\.com\/shuck-dev\/volley\/pull\/(\d+)/

// A piped create leaves no URL in the output, so the branch's PR is the fallback.
const HEAD_FLAG = /(?:--head|-H)[\s=]+["']?([^\s"']+)/
const REPO_FLAG = /(?:--repo|-R)[\s=]+["']?([^\s"']+)/

function headOf(command) {
  return command.match(HEAD_FLAG)?.[1]?.replace(/^[^:]*:/, "") ?? ""
}

// Only the create's own --head names a PR to look up, because the session's cwd is not where the command ran.
async function branchPr(workingDirectory, command, head) {
  try {
    if (!head) return null

    const repo = command.match(REPO_FLAG)?.[1]
    const { stdout } = await run(
      "gh",
      ["pr", "list", ...(repo ? ["-R", repo] : []), "--head", head, "--state", "open", "--json", "number", "-q", ".[0].number"],
      { cwd: workingDirectory, timeout: LOOKUP_TIMEOUT_MS },
    )

    return /^\d+$/.test(stdout.trim()) ? Number(stdout.trim()) : null
  } catch {
    return null
  }
}

function mentions(brief, number) {
  return new RegExp("(^|[^0-9])" + number + "([^0-9]|$)").test(brief)
}

// A brief may write the branch bare, as origin/<branch>, as a full ref or in a git range.
const BRANCH_START = "(^|[^A-Za-z0-9._/-]|\\.\\.)(refs/heads/|(refs/remotes/)?origin/)?"
// A dot ends the name only at the end of a sentence, so the base of a range does not count.
const BRANCH_END = "($|[^A-Za-z0-9_/.-]|\\.($|[^A-Za-z0-9_/.-]))"

// A whole-name match: `chore/foo` is not in `chore/foobar`, and `other/bran` is not in `other/branch`.
export function namesBranch(brief, branch) {
  // No PR's head is main, but a create without --head can take it from the session directory.
  if (!branch || branch === "main") return false

  const escaped = branch.replace(/[^A-Za-z0-9_]/g, "\\$&")

  return new RegExp(BRANCH_START + escaped + BRANCH_END).test(brief)
}

// The text a reviewer was briefed with, so JSON escapes like \n do not abut a branch name.
function briefText(value) {
  if (typeof value === "string") return value
  if (Array.isArray(value)) return value.map(briefText).join(" ")
  if (value && typeof value === "object") return Object.values(value).map(briefText).join(" ")
  return ""
}

async function currentBranch(workingDirectory) {
  try {
    const { stdout } = await run("git", ["-C", workingDirectory, "branch", "--show-current"], { timeout: LOOKUP_TIMEOUT_MS })

    return stdout.trim()
  } catch {
    return ""
  }
}

function reviewerDispatch(tool, input) {
  if (tool === "subagent" || tool === "task") {
    return REVIEWERS.has(input?.agent ?? input?.subagent_type)
  }

  if (tool === "swarm_dispatch") {
    const minions = Array.isArray(input?.minions) ? input.minions : []

    return minions.some((minion) => REVIEWERS.has(minion?.agent))
  }

  return false
}

export default Plugin.define({
  id: "battle-check",
  async setup(context) {
    const pending = new Map()
    const briefs = new Map()

    function record(sessionID) {
      let entries = pending.get(sessionID)

      if (!entries) {
        entries = new Map()
        pending.set(sessionID, entries)
      }

      return entries
    }

    await context.tool.hook("execute.before", (event) => {
      if (!reviewerDispatch(event.tool, event.input)) return
      const brief = briefText(event.input)
      const seen = briefs.get(event.sessionID) ?? []
      seen.push(brief)
      briefs.set(event.sessionID, seen)

      for (const [number, entry] of pending.get(event.sessionID) ?? []) {
        if (mentions(brief, number) || namesBranch(brief, entry.branch)) entry.reviewed = true
      }
    })

    await context.tool.hook("execute.after", async (event) => {
      if (event.tool !== "bash" || event.status !== "completed") return
      const command = event.input?.command

      if (typeof command !== "string" || !CREATE.test(command)) return

      const content = event.result?.content
      const output = typeof content === "string" ? content : ""
      const match = output.match(PR_URL)
      const workingDirectory = context.directory ?? process.cwd()
      const head = headOf(command)
      const number = match ? Number(match[1]) : await branchPr(workingDirectory, command, head)

      if (!number) return

      const branch = head || (await currentBranch(workingDirectory))
      const named = (briefs.get(event.sessionID) ?? []).some((brief) => namesBranch(brief, branch))
      record(event.sessionID).set(number, { reviewed: named, reminded: false, branch })
    })

    const controller = new AbortController()
    void (async () => {
      for await (const event of context.event.subscribe({ signal: controller.signal, types: ["session.idle"] })) {
        const sessionID = event.data?.sessionID
        const entries = sessionID ? pending.get(sessionID) : null

        if (!entries) continue

        for (const [number, entry] of entries) {
          if (entry.reviewed || entry.reminded) continue
          entry.reminded = true
          try {
            await promptAsPlugin(
              context,
              sessionID,
              `battle-check: PR #${number} was opened this session with no reviewer dispatched against it. Run the battle before you stop: a main PR gets its path-matched reviewers; an off-stream PR (a sweep, chore, docs, config or small fix) gets one reviewer, the best path-matched one, code-quality when nothing narrower fits.`,
            )
          } catch {}
        }
      }
    })()

    return () => controller.abort()
  },
})
