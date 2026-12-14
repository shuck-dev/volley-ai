// Git and shell command guards for cases too complex for opencode.json permission patterns.
// Simple deny rules, such as gh pr merge, gh release delete, git rebase and git branch -D, live in opencode.json.
// A guard that cannot parse its input fails open and does not throw.

import { spawnSync } from "node:child_process"
import { homedir } from "node:os"
import { basename, isAbsolute, join } from "node:path"

import { Plugin } from "@opencode/plugin"

const VOLLEY_AI_TOPLEVEL = "/home/josh/gamedev/volley-ai"
const PUSH_TO_MAIN = /git\s+(?:-C\s+\S+\s+)?push\s+(?:-u\s+)?\S*\s+(?:main|master)(?:\s|$)/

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

// The first path word of a cd, pushd or git -C argument list, quotes removed.
// A leading option (cd -P) is skipped.
function firstPathWord(text) {
  const match = text.match(/^\s*(?:-[-\w]+\s+)*(?:"([^"]*)"|'([^']*)'|([^\s;&|()]+))/)

  return match ? (match[1] ?? match[2] ?? match[3]) : ""
}

// A directory word against the directory it is read from: ~ expands, a relative path joins the base.
function resolveDir(base, target) {
  const expanded = target === "~" || target.startsWith("~/") ? homedir() + target.slice(1) : target

  return isAbsolute(expanded) || !base ? expanded : join(base, expanded)
}

// git runs in a directory: its toplevel decides, and a directory that does not resolve is judged by its path text.
function dirIsVolleyAi(dir) {
  const result = spawnSync("git", ["-C", dir, "rev-parse", "--show-toplevel"], { encoding: "utf8" })
  const top = result.status === 0 ? result.stdout.trim() : ""

  if (top) return top === VOLLEY_AI_TOPLEVEL || basename(top) === "volley-ai"

  return dir.includes("volley-ai")
}

// Reads the command one simple command at a time, in order, so each git is judged where it runs.
// A cd or pushd moves the directory for the rest of the command.
// Quotes and backslashes keep their text in one command, and ( ) scope a cd to its subshell.
// Returns how many commands match the pattern and how many of those run outside volley-ai.
// hooks/git-guards.sh walk_commands is the twin: change them together.
export function walkCommands(command, pattern, workingDirectory) {
  let dir = workingDirectory ?? ""
  let seg = ""
  let quote = ""
  let matched = 0
  let outside = 0
  const savedDirs = []

  const consume = () => {
    const text = seg
    seg = ""
    const cd = text.match(/^\s*(?:cd|pushd)(?:\s|$)/)

    if (cd) {
      // cd - returns to a directory this walk does not track, so it stays unresolved and is judged outside.
      const target = firstPathWord(text.slice(cd[0].length)) || homedir()
      dir = target === "-" ? "-" : resolveDir(dir, target)

      return
    }
    if (!pattern.test(text)) return

    let gitDir = dir
    const withC = text.match(/.*git\s+-C\s+(.*)/)

    if (withC) gitDir = resolveDir(dir, firstPathWord(withC[1]))
    matched += 1

    if (gitDir ? !dirIsVolleyAi(gitDir) : !command.includes("volley-ai")) outside += 1
  }

  for (let position = 0; position < command.length; position += 1) {
    const char = command[position]

    if (quote) {
      seg += char
      if (char === quote) quote = ""
      continue
    }
    if (char === "'" || char === '"') {
      quote = char
      seg += char
    } else if (char === "\\") {
      seg += char + (command[position + 1] ?? "")
      position += 1
    } else if (";&|\n".includes(char)) {
      consume()
    } else if (char === "(") {
      consume()
      savedDirs.push(dir)
    } else if (char === ")") {
      consume()
      if (savedDirs.length > 0) dir = savedDirs.pop()
    } else {
      seg += char
    }
  }
  consume()

  return { matched, outside }
}

// A push to main or master that runs outside volley-ai, by the repo each git targets.
export function pushToGameMain(command, workingDirectory) {
  if (!PUSH_TO_MAIN.test(command)) return false

  return walkCommands(command, PUSH_TO_MAIN, workingDirectory).outside > 0 && !/(?:--force|--delete)/.test(command)
}

export default Plugin.define({
  id: "git-guards",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const command = event.input?.command

      if (typeof command !== "string" || command.length === 0) return

      // block-direct-push-to-main on volley game repo only, not volley-ai.
      if (pushToGameMain(command, event.cwd ?? context.directory ?? process.cwd())) {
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
