// Output-length caps, ported from the four *-body-cap hooks. Each denies when
// THIS call sets a field longer than its cap; state-only saves (field absent)
// pass. Fail open on anything unparseable.
//
//   linear-issue-body-cap     : mcp linear save_issue, description > 600
//   linear-comment-body-cap   : mcp linear save_comment, body > 300
//   synthesis-body-cap        : bash, gh ... bot-review.yml, -f body= > 300
//   reviewer-inline-comment-cap: bash, gh api pulls/.../{reviews,comments} POST,
//                                any "body":"..." > 300
//
// MCP tool names are matched loosely (/linear/ + save_issue/save_comment) since
// the exact namespaced name depends on the configured server id.
//
// After a save_issue that edits the body (description or patch), the saved
// description is measured too: a patch carries no full body for the pre-check.
// The edit has already landed, so the warning is prepended to the result and
// tells the agent to cut the body back now.

import { Plugin } from "@opencode/plugin"

const ISSUE_CAP = 600
const COMMENT_CAP = 300
const SYNTH_CAP = 300
const INLINE_CAP = 300

// The saved issue's description from a save_issue result: the first `description`
// string in document order, on the result object or inside JSON text content.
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
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      const tool = event.tool
      const args = event.input ?? {}

      // Linear issue body cap (only when description is being set).
      if (/linear/i.test(tool) && /save_issue/i.test(tool)) {
        const description = args.description
        if (typeof description === "string" && description.length > ISSUE_CAP) {
          throw new Error(
            `Issue body is ${description.length} chars; the cap is ${ISSUE_CAP}. Cut the body to the ask and its criteria; genuine design depth goes in the linked doc or a Linear document, and build details drop. Never route the overflow into a comment or a second ticket.`
          )
        }
        return
      }

      // Linear comment body cap.
      if (/linear/i.test(tool) && /save_comment/i.test(tool)) {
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
        const cmd = typeof args.command === "string" ? args.command : ""
        if (!cmd) return

        // synthesis-body-cap: gated to bot-review.yml, the -f body=... value.
        if (cmd.includes("bot-review.yml")) {
          const synthesis = cmd.match(/-f body=(['"])([\s\S]*?)\1/)
          if (synthesis && synthesis[2].length > SYNTH_CAP) {
            throw new Error(
              `Synthesis verdict body is ${synthesis[2].length} chars; the cap is ${SYNTH_CAP}. Collapse to the resolved-findings clause and the verdict; the inline threads carry the detail.`
            )
          }
        }

        // reviewer-inline-comment-cap: POST to pulls/.../{reviews,comments},
        // worst "body":"..." value.
        if (/pulls\/[^ ]*\/(reviews|comments)/.test(cmd) && /(-X )?POST/.test(cmd)) {
          const bodies = [...cmd.matchAll(/"body"\s*:\s*"((?:[^"\\]|\\.)*)"/g)]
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

    await ctx.tool.hook("execute.after", (event) => {
      try {
        if (!/linear/i.test(event.tool) || !/save_issue/i.test(event.tool)) return
        if (event.status !== "completed") return
        const args = event.input ?? {}
        if (args.description == null && args.patch == null) return
        const result = event.result
        const body = savedIssueBody(result)
        if (typeof body !== "string" || body.length <= ISSUE_CAP) return
        const warning =
          `[caps: The saved issue body is now ${body.length} chars; the cap is ${ISSUE_CAP}, and a patch is bound by it too. ` +
          `The edit already landed: cut the body back to ${ISSUE_CAP} now with a save_issue that sends the full description. ` +
          `Never route the overflow into a comment or a second ticket.]\n`
        const content = typeof result?.content === "string" ? result.content : ""
        event.result = { ...result, content: warning + content }
      } catch {}
    })
  },
})
