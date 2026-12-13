// Git and shell command guards for cases too complex for opencode.json permission patterns.
// Simple deny rules, such as gh pr merge, gh release delete, git rebase and git branch -D, live in opencode.json.
// A guard that cannot parse its input fails open and does not throw.

import { Plugin } from "@opencode/plugin"

// Scratch files Claude will not commit carry zz in the name, and an rm of those alone is allowed.
// Anything the parse cannot vouch for, such as quotes, variables, braces or unknown flags, is not a zz rm, so it falls to the old checks.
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
// Other commands may share the line, because the plugin has no allow and the normal permission flow covers the whole line.
export function onlyZzRm(command) {
  let found = false
  for (const seg of command.split(/[;&|`()\n]/)) {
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
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const command = event.input?.command

      if (typeof command !== "string" || command.length === 0) return

      // block-direct-push-to-main on volley game repo only, not volley-ai.
      const pushToMain = /git\s+push\s+(?:-u\s+)?\S*\s+(?:main|master)(\s|$)/.test(command)

      if (pushToMain && !/volley-ai/.test(command) && !/(?:--force|--delete)/.test(command)) {
        throw new Error(
          "Direct push to main/master on the game repo is blocked. Push to a feature branch and land via PR."
        )
      }

      // The rm-permission-reason matches rm as a command token, after a start, whitespace, separator, slash, backslash or subshell character.
      const rmInvoked = /(^|[\s&|;`($\\/])rm\s/.test(command)
      if (rmInvoked && !onlyZzRm(command)) {
        // Chained/piped: a separator, subshell, or newline alongside the rm.
        if (command.includes("\n") || /(&&|\|\||;|\||`|\$\()/.test(command)) {
          throw new Error(
            "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step."
          )
        }
        // Standalone rm -rf: recursive AND force, any spelling.
        const recursive = /(-[a-zA-Z]*[rR]|--recursive)/.test(command)
        const force = /(-[a-zA-Z]*f|--force)/.test(command)

        if (recursive && force) {
          throw new Error(
            "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh."
          )
        }
        // Standalone plain rm: allowed.
      }
    })
  },
})
