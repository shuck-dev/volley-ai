// Output-length caps on Linear issues, comments, synthesis verdicts and inline review comments.
// Denies a call over its cap and warns when a body edit leaves the saved issue over the cap.

import { Plugin } from "@opencode/plugin"

const ISSUE_CAP = 600
const COMMENT_CAP = 300
const SYNTH_CAP = 300
const INLINE_CAP = 300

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

export default Plugin.define({
  id: "caps",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      const tool = event.tool
      const args = event.input ?? {}

      // Linear issue body cap (only when description is being set).
      if (/linear/i.test(tool) && ISSUE_SAVE_TOOL.test(tool)) {
        const worst = Math.max(0, ...fullBodies(args.description).map((body) => body.length))

        if (worst > ISSUE_CAP) {
          throw new Error(
            `Issue body is ${worst} chars; the cap is ${ISSUE_CAP}. Cut the body to the ask and its criteria; genuine design depth goes in the linked doc or a Linear document, and build details drop. Never route the overflow into a comment or a second issue.`
          )
        }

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

        if (typeof body !== "string" || body.length <= ISSUE_CAP) return
        const warning =
          `[caps: The saved issue body is now ${body.length} chars; the cap is ${ISSUE_CAP}, and a patch is bound by it too. ` +
          `The edit already landed: cut the body back to ${ISSUE_CAP} now with a save that sends the full description. ` +
          `Never route the overflow into a comment or a second issue.]\n`
        const content = typeof result?.content === "string" ? result.content : ""
        event.result = { ...result, content: warning + content }
      } catch {}
    })
  },
})
