// Review-verdict guard, which blocks agents from posting verdict bodies to the PR conversation tab.
// Any call that puts a verdict body on the conversation thread is banned, because inline diff lines are the correct channel for findings.
// Case 1 is a non-empty body on a review submitted with --comment, a commented verdict and the self-approval trap.
// Case 2 is a gh api path matching pulls/.../reviews with a body but no comments, the REST equivalent of the same trap.
// Unparseable input or an unhandled tool fails open and does not throw.

import { Plugin } from "@opencode/plugin"

export default Plugin.define({
  id: "review-verdict-guard",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const command = event.input?.command

      if (typeof command !== "string" || command.length === 0) return

      // Case 1 is the banned self-approval trap, which posts a verdict body to the conversation tab.
      if (/(^|[;&|\s])gh\s+pr\s+review(\s|$)/.test(command)) {
        const hasComment = /--comment(\s|$)/.test(command)
        const hasBody = /--body(\s|=)/.test(command)

        if (hasComment && hasBody) {
          const bodyMatch = command.match(/--body(?:=(\S+)|\s+(\S+))/)

          if (bodyMatch) {
            const bodyValue = bodyMatch[1] ?? bodyMatch[2] ?? ""
            const empty =
              bodyValue === '""' || bodyValue === "''" || bodyValue.length === 0

            if (!empty) {
              throw new Error(
                "gh pr review --comment --body posts a COMMENTED verdict to the conversation tab. This is banned (reviewers skill: self-approval trap). On approve, report only to the dispatcher; on block, use the gh api reviews subresource with inline line comments, not --body."
              )
            }
          }
        }
      }

      // Case 2 sends the body through a form flag with no comments flag, the same verdict-to-conversation problem as case 1.
      if (/gh\s+api\s+.*pulls\/[^\s]*\/reviews(\s|$)/.test(command)) {
        const hasBodyFlag = /(^|\s)-f\s+body=/.test(command)
        const hasCommentsFlag = /(^|\s)-f\s+comments=/.test(command)

        if (hasBodyFlag && !hasCommentsFlag) {
          throw new Error(
            "gh api .../reviews with -f body= but without -f comments= posts a verdict body to the conversation tab. This is banned. Use -f comments= for inline line comments, and include body only when you also provide comments."
          )
        }
      }
    })
  },
})
