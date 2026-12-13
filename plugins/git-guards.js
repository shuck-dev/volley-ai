// Git/shell command guards for cases too complex for opencode.json permission
// patterns. Simple deny rules (gh pr merge, gh release delete, git rebase, git
// branch -D, etc.) live in opencode.json.
//
// Fail open: a guard that cannot parse its input does not throw.

import { Plugin } from "@opencode/plugin"

// zz-scratch rm: scratch files Claude will not commit carry zz in the name, and
// an rm of those alone is allowed. Anything the parse cannot vouch for (quotes,
// variables, braces, unknown flags) is not a zz rm, so it falls to the old checks.
const RM_TOKEN = /(^|[\s&|;`($\\/])rm\s/
const SAFE_SEGMENT = /^[A-Za-z0-9_./*?~=+,@:%\s-]*$/

function isZzRmSegment(seg) {
  if (!SAFE_SEGMENT.test(seg)) return false
  const words = seg.trim().split(/\s+/)
  if (words[0] !== "rm") return false
  let pastOpts = false
  let targets = 0
  for (const word of words.slice(1)) {
    if (!pastOpts) {
      if (word === "--") {
        pastOpts = true
        continue
      }
      if (word === "--force" || word === "--verbose") continue
      if (word.startsWith("-")) {
        if (!/^-[fviI]+$/.test(word)) return false
        continue
      }
    }
    if (!word.slice(word.lastIndexOf("/") + 1).includes("zz")) return false
    targets += 1
  }
  return targets > 0
}

// True when the command holds at least one rm and every rm in it is a zz rm.
// Other commands may share the line: the plugin has no allow, so it only
// declines to throw, and the normal permission flow covers the whole line.
export function onlyZzRm(cmd) {
  let found = false
  for (const seg of cmd.split(/[;&|`()\n]/)) {
    const unquoted = seg.replace(/'[^']*'/g, "").replace(/"[^"]*"/g, "")
    if (/^\s*rm(\s|$)/.test(seg) || RM_TOKEN.test(unquoted)) {
      if (!isZzRmSegment(seg)) return false
      found = true
    }
  }
  return found
}

export default Plugin.define({
  id: "git-guards",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const cmd = event.input?.command
      if (typeof cmd !== "string" || cmd.length === 0) return

      // block-direct-push-to-main on volley game repo only, not volley-ai.
      const pushToMain = /git\s+push\s+(?:-u\s+)?\S*\s+(?:main|master)(\s|$)/.test(cmd)
      if (pushToMain && !/volley-ai/.test(cmd) && !/(?:--force|--delete)/.test(cmd)) {
        throw new Error(
          "Direct push to main/master on the game repo is blocked. Push to a feature branch and land via PR."
        )
      }

      // rm-permission-reason: rm as a command token (start, whitespace,
      // separator, slash, backslash, or subshell char before it).
      const rmInvoked = /(^|[\s&|;`($\\/])rm\s/.test(cmd)
      if (rmInvoked && !onlyZzRm(cmd)) {
        // Chained/piped: a separator, subshell, or newline alongside the rm.
        if (cmd.includes("\n") || /(&&|\|\||;|\||`|\$\()/.test(cmd)) {
          throw new Error(
            "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step."
          )
        }
        // Standalone rm -rf: recursive AND force, any spelling.
        const recursive = /(-[a-zA-Z]*[rR]|--recursive)/.test(cmd)
        const force = /(-[a-zA-Z]*f|--force)/.test(cmd)
        if (recursive && force) {
          throw new Error(
            "Recursive force-delete (rm -rf) is not run unattended. Remove a directory's contents in a reviewed step, or ask Josh."
          )
        }
        // Standalone plain rm: allowed.
      }
    })
  },
})
