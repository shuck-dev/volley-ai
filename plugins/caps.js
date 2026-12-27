// Caps on Linear bodies and their criteria, PR bodies, synthesis verdicts and inline comments.
// Denies a call over a cap and warns when a body edit leaves the saved issue over one.

import { spawnSync } from "node:child_process"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

import { prependToResult } from "./lib/tool-result.js"

const ISSUE_CAP = 600
const CRITERIA_CAP = 4
const COMMENT_CAP = 300
const SYNTH_CAP = 300
const INLINE_CAP = 300

// The PR body cap lives in the hook, which parses the command and reads the body file.
const CAPS_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "caps.py")

const CRITERIA_WAY_OUT =
  "Merge criteria that describe one behaviour first; " +
  "if the work is really two pieces, give each its own issue and criteria."

const SECTION_BOUNDARY = /^(?:#{1,6}[ \t]|(?:<u>)?(\*\*|__)(?:(?!\1).)+\1:?(?:<\/u>)?:?[ \t]*$)/
const CRITERIA_TITLE =
  /^(?:#{1,6}[ \t]+)?(?:<u>)?(?:\*\*|__)?acceptance criteria:?(?:\*\*|__)?:?(?:<\/u>)?:?[ \t]*$/i
const LIST_ITEM = /^(?:[-*]|\d+[.)]) /

// A leading letter before CreateIssue, UpdateIssue, PostComment or EditComment makes another tool.
// The tool names are case-sensitive, as the hook's exact names are, so BulkUpdateIssue passes.
const ISSUE_SAVE_TOOL = /(save_issue|(?<![A-Za-z])(Create|Update)Issue)$/
const COMMENT_TOOL = /(save_comment|(?<![A-Za-z])(Post|Edit)Comment)$/

// UpdateIssue sends a description string or a list of {type: patch | replace, value} operations.
// A string or a replace value is a full body, and a patch operation is not.
export function fullBodies(description) {
  if (typeof description === "string") return [description]
  if (!Array.isArray(description)) return []

  return description
    .filter((operation) => operation?.type === "replace" && typeof operation.value === "string")
    .map((operation) => operation.value)
}

// Counts unindented bullets and numbered items under an "Acceptance criteria" title line.
export function countCriteria(body) {
  let count = 0
  let inside = false

  for (const line of body.split(/\r?\n/)) {
    if (CRITERIA_TITLE.test(line)) inside = true
    else if (SECTION_BOUNDARY.test(line)) inside = false
    else if (inside && LIST_ITEM.test(line)) count += 1
  }

  return count
}

// One message naming each limit broken, or an empty string.
function limitProblems(length, criteriaCount, lengthMessage, criteriaMessage) {
  const problems = []

  if (length > ISSUE_CAP) problems.push(lengthMessage(length))
  if (criteriaCount > CRITERIA_CAP) problems.push(criteriaMessage(criteriaCount))

  return problems.join(" ")
}

const issueMessage = (length) =>
  `Issue body is ${length} chars; the cap is ${ISSUE_CAP}. Cut the body to the ask and its criteria; genuine design depth goes in the linked doc or a Linear document, and build details drop. Never move cut text into a comment or a second issue.`

const criteriaMessage = (count) =>
  `Issue body has ${count} acceptance criteria; the limit is ${CRITERIA_CAP}. ${CRITERIA_WAY_OUT}`

const savedMessage = (length) =>
  `The saved issue body is now ${length} chars; the cap is ${ISSUE_CAP}, and a patch is bound by it too. ` +
  `The edit already landed: cut the body back to ${ISSUE_CAP} now with a save that sends the full description. ` +
  `Never move cut text into a comment or a second issue.`

const savedCriteriaMessage = (count) =>
  `The saved issue body now has ${count} acceptance criteria; the limit is ${CRITERIA_CAP}. ` +
  `The edit already landed: save the full description again within the limit. ${CRITERIA_WAY_OUT}`

function editsBody(args) {
  return args.description != null || args.patch != null
}

// The saved issue's description from a save_issue result is the first `description` string in document order.
// It sits on the result object or inside JSON text content.
export function savedIssueBody(result) {
  const find = (value) => {
    if (typeof value === "string") {
      try {
        return find(JSON.parse(value))
      } catch {
        return null
      }
    }

    if (Array.isArray(value)) {
      for (const item of value) {
        const found = find(item)

        if (found !== null) return found
      }

      return null
    }

    if (value && typeof value === "object") {
      if (typeof value.description === "string") return value.description
      for (const item of Object.values(value)) {
        const found = find(item)

        if (found !== null) return found
      }
    }

    return null
  }

  return find(result)
}

// The hook's deny reason for a command, or null. A script that fails answers nothing.
function hookReason(command, workingDirectory) {
  const input = JSON.stringify({ tool_name: "Bash", tool_input: { command }, cwd: workingDirectory })
  const result = spawnSync("python3", [CAPS_SCRIPT], { input, encoding: "utf8" })

  if (result.stderr) process.stderr.write(result.stderr)

  try {
    return JSON.parse(result.stdout).hookSpecificOutput?.permissionDecisionReason ?? null
  } catch {
    return null
  }
}

export default Plugin.define({
  id: "caps",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      const tool = event.tool
      const args = event.input ?? {}

      // Linear issue body cap (only when description is being set).
      if (/linear/i.test(tool) && ISSUE_SAVE_TOOL.test(tool)) {
        const bodies = fullBodies(args.description)
        const length = Math.max(0, ...bodies.map((body) => body.length))
        const criteriaCount = Math.max(0, ...bodies.map(countCriteria))
        const reason = limitProblems(length, criteriaCount, issueMessage, criteriaMessage)

        if (reason) throw new Error(reason)

        return
      }

      // Linear comment body cap.
      if (/linear/i.test(tool) && COMMENT_TOOL.test(tool)) {
        const body = args.body

        if (typeof body === "string" && body.length > COMMENT_CAP) {
          throw new Error(
            `Comment body is ${body.length} chars; the cap is ${COMMENT_CAP}. Collapse to the clause that matters; push depth into the issue body, the linked doc, or the git log.`
          )
        }

        return
      }

      // Bash-gated caps.
      if (tool === "bash") {
        const command = typeof args.command === "string" ? args.command : ""

        if (!command) return

        // synthesis-body-cap: gated to bot-review.yml, the -f body=... value.
        if (command.includes("bot-review.yml")) {
          const synthesis = command.match(/-f body=(['"])([\s\S]*?)\1/)

          if (synthesis && synthesis[2].length > SYNTH_CAP) {
            throw new Error(
              `Synthesis verdict body is ${synthesis[2].length} chars; the cap is ${SYNTH_CAP}. Collapse to the resolved-findings clause and the verdict; the inline threads carry the detail.`
            )
          }
        }

        // The inline cap measures the worst body value of a POST to pulls/.../{reviews,comments}.
        if (/pulls\/[^ ]*\/(reviews|comments)/.test(command) && /(-X )?POST/.test(command)) {
          const bodies = [...command.matchAll(/"body"\s*:\s*"((?:[^"\\]|\\.)*)"/g)]
          let worst = 0

          for (const bodyMatch of bodies) {
            let bodyText = bodyMatch[1]
            try {
              bodyText = JSON.parse('"' + bodyMatch[1] + '"')
            } catch {}
            worst = Math.max(worst, bodyText.length)
          }

          if (worst > INLINE_CAP) {
            throw new Error(
              `An inline review comment is ${worst} chars; the cap is ${INLINE_CAP}. A finding is one clause: name the concern and the fix, anchored to the line. Push the reasoning into the dispatcher report, not the PR thread.`
            )
          }
        }

        if (/\bgh\b/.test(command) && /\bpr\b/.test(command)) {
          const reason = hookReason(command, event.cwd ?? context.directory ?? process.cwd())

          if (reason) throw new Error(reason)
        }
      }
    })

    await context.tool.hook("execute.after", (event) => {
      try {
        if (!/linear/i.test(event.tool) || !ISSUE_SAVE_TOOL.test(event.tool)) return
        if (event.status !== "completed") return
        const args = event.input ?? {}

        if (!editsBody(args)) return
        const result = event.result
        const body = savedIssueBody(result)

        if (typeof body !== "string") return
        const reason = limitProblems(body.length, countCriteria(body), savedMessage, savedCriteriaMessage)

        if (reason) prependToResult(event, `[caps: ${reason}]\n`)
      } catch {}
    })
  },
})
