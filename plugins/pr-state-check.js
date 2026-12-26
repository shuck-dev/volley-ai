// PR-state hydrate check, ported from pr-mention-state-check.sh (Claude Stop hook).
// Claude blocked a turn that claimed a PR's state without a live gh read that turn.
// OpenCode has no pre-turn-end block, so on session.idle it re-prompts once via context.session.prompt when the turn claimed PR state but ran no gh PR read.
// That is reliable in the TUI, where Volley runs, and the run-mode teardown race in the migration plan does not apply there.
// Because session.idle fires after the loop breaks, this is a re-entry as a fresh turn, not a true block, and it is loop-guarded to once per idle trigger.

import { Plugin } from "@opencode/plugin"

import { promptAsPlugin } from "./lib/plugin-prompt.js"

export const STATE_CLAIM =
  /\b(merged|is open|is closed|reopened|blocked|approve|approves|approved|approval|passing|passed|failing|failed|mergeable|queued|landed|ready to merge|auto-?merge|all checks|checks? (pass|green|red|fail)|review (passed|verdict|blocked|approved)|green|red)\b/i
export const MENTIONS_PR = /(?<!\b(?:GitHub\s)?issue\s|ticket\s)#\d+|\bPRs?\b|pull request/i
export const GH_READ = /gh pr (view|list|status|checks)|gh api[^\n]*(\/pulls|\/issues)/i

export default Plugin.define({
  id: "pr-state-check",
  async setup(context) {
    // Per session, whether a gh PR read ran during the current turn.
    const ghReadThisTurn = new Map() // sessionID -> bool
    // Loop guard for sessions already re-prompted, which do not re-fire until a new turn.
    const reprompted = new Set()

    // Watch bash calls to note a live gh PR-read in the turn.
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const command = event.input?.command

      if (typeof command === "string" && GH_READ.test(command)) {
        ghReadThisTurn.set(event.sessionID, true)
      }
      // A fresh tool call means the turn is live again, so clear the loop guard.
      reprompted.delete(event.sessionID)
    })

    const controller = new AbortController()
    void (async () => {
      for await (const event of context.event.subscribe({ signal: controller.signal, types: ["session.idle"] })) {
        const sessionID = event.data?.sessionID

        if (!sessionID) continue
        if (reprompted.has(sessionID)) continue // already nudged this idle

        const hadRead = ghReadThisTurn.get(sessionID) === true
        ghReadThisTurn.delete(sessionID) // reset for next turn

        if (hadRead) continue // a live read grounds any claim; nothing to do

        // Fetch the last assistant message text to see if it claimed a PR state.
        let text = ""
        try {
          const messages = await context.session.context({ sessionID })

          for (let index = messages.length - 1; index >= 0; index--) {
            const message = messages[index]

            if (message.type !== "assistant") continue
            text = (message.content ?? [])
              .filter((part) => part.type === "text")
              .map((part) => part.text || "")
              .join("\n")
            break
          }
        } catch {
          continue // fail open: cannot read messages, do not nag
        }

        if (!(MENTIONS_PR.test(text) && STATE_CLAIM.test(text))) continue

        reprompted.add(sessionID)
        try {
          await promptAsPlugin(
            context,
            sessionID,
            "state-check: your last response referenced a PR or challenge state " +
              "without a live gh read this turn. Run the gh read now " +
              "(gh pr view <n> --json state,mergeable,reviewDecision, or gh pr checks <n>), " +
              "correct any claim that does not match, then stop.",
          )
        } catch {
          // Fail open.
        }
      }
    })()

    return () => controller.abort()
  },
})
