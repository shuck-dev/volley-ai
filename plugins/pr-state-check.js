// PR-state hydrate check, ported from pr-mention-state-check.sh (Claude Stop hook).
// Claude blocked a turn that claimed a PR's state without a live gh read that turn.
// OpenCode has no pre-turn-end block; the equivalent is: on session.idle (turn
// finished), if the turn claimed PR state but ran no gh PR-read, RE-PROMPT once via
// ctx.session.prompt to force a hydrate. Reliable in the TUI, where Volley runs
// (the run-mode teardown race noted in the migration plan does not apply in the TUI).
//
// session.idle fires AFTER the loop breaks, so this is a re-entry (a fresh turn),
// not a true block. Loop-guarded: we only re-prompt once per idle-trigger.

import { Plugin } from "@opencode/plugin"

const STATE_CLAIM =
  /\b(merged|is open|is closed|reopened|blocked|approve|approves|approved|approval|passing|passed|failing|failed|mergeable|queued|landed|ready to merge|auto-?merge|all checks|checks? (pass|green|red|fail)|review (passed|verdict|blocked|approved)|green|red)\b/i
const MENTIONS_PR = /(?<!\b(?:GitHub\s)?issue\s|ticket\s)#\d+|\bPRs?\b|pull request/i
const GH_READ = /gh pr (view|list|status|checks)|gh api[^\n]*(\/pulls|\/issues)/i

export default Plugin.define({
  id: "pr-state-check",
  async setup(ctx) {
    // Per-session: did a gh PR-read run during the current turn?
    const ghReadThisTurn = new Map() // sessionID -> bool
    // Loop guard: sessions we already re-prompted, do not re-fire until a new turn.
    const reprompted = new Set()

    // Watch bash calls to note a live gh PR-read in the turn.
    await ctx.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const cmd = event.input?.command
      if (typeof cmd === "string" && GH_READ.test(cmd)) {
        ghReadThisTurn.set(event.sessionID, true)
      }
      // A fresh tool call means the turn is live again; clear the loop guard.
      reprompted.delete(event.sessionID)
    })

    const controller = new AbortController()
    void (async () => {
      for await (const event of ctx.event.subscribe({ signal: controller.signal, types: ["session.idle"] })) {
        const sessionID = event.data?.sessionID
        if (!sessionID) continue
        if (reprompted.has(sessionID)) continue // already nudged this idle

        const hadRead = ghReadThisTurn.get(sessionID) === true
        ghReadThisTurn.delete(sessionID) // reset for next turn
        if (hadRead) return // a live read grounds any claim; nothing to do

        // Fetch the last assistant message text to see if it CLAIMED a PR state.
        let text = ""
        try {
          const msgs = await ctx.session.context({ sessionID })
          for (let index = msgs.length - 1; index >= 0; index--) {
            const message = msgs[index]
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
          await ctx.session.prompt({
            sessionID,
            text:
              "state-check: your last response referenced a PR or challenge state " +
              "without a live gh read this turn. Run the gh read now " +
              "(gh pr view <n> --json state,mergeable,reviewDecision, or gh pr checks <n>), " +
              "correct any claim that does not match, then stop.",
          })
        } catch {
          // fail open
        }
      }
    })()

    return () => controller.abort()
  },
})
