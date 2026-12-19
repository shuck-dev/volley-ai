// Git and shell command guards for cases too complex for opencode.json permission patterns.
// Simple deny rules, such as gh pr merge, gh release delete, git rebase and git branch -D, live in opencode.json.
// A guard that cannot parse its input fails open and does not throw.

import { spawnSync } from "node:child_process"
import { statSync } from "node:fs"
import { homedir } from "node:os"
import { dirname, isAbsolute, join } from "node:path"
import { fileURLToPath } from "node:url"

import { Plugin } from "@opencode/plugin"

const DIRECT_TO_MAIN_GIT_DIRS = new Set(["/home/josh/gamedev/volley-ai/.git", "/home/josh/gamedev/office/.git"])
const PUSH_TO_MAIN = /git\s+(?:[^;&|]*\s)?push(?:\s|$)|xargs\s+(?:[^;&|]*\s)?git\s+(?:[^;&|]*\s)?push/

// A command starting with one of these is run by something the walk cannot follow.
const UNTRACKED_FIRST_WORDS = new Set(
  "{ } if then else elif fi while until do done for case esac ! time command builtin exec eval sh bash zsh dash env xargs popd sudo nohup coproc select function export source . alias declare typeset readonly local".split(" ")
)

// A git that takes its repository from somewhere other than its directory or its one -C.
const REDIRECTED_GIT = /GIT_DIR=|GIT_WORK_TREE=|(^|\s)env(\s|$)|xargs|\s-c|--git-dir|--work-tree/

// hooks/command-rules.py parses the command the way a shell would and judges what runs, so a quoted string, a comment or a message is data.
// hooks/git-guards.py calls the same script: the push gate, the delete rules and the other deleters live there once.
// A script that fails answers nothing, and the command is allowed.
const RULES_SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "..", "hooks", "command-rules.py")

export function commandRules(command, script = RULES_SCRIPT) {
  const result = spawnSync("python3", [script], { input: command, encoding: "utf8" })

  if (result.status !== 0 || !result.stdout) return null

  try {
    return JSON.parse(result.stdout)
  } catch {
    return null
  }
}

// What the delete rules decide for a command: "allow" (zz scratch file removal only), "ask", "deny" or "none", with the reason.
// OpenCode has no return-an-ask primitive, so the plugin acts on "deny" alone and leaves "ask" to opencode.json permissions.
export function deleteVerdict(command, script = RULES_SCRIPT) {
  return commandRules(command, script)?.delete ?? { decision: "none", reason: "" }
}

export function deleteDecision(command, script = RULES_SCRIPT) {
  return deleteVerdict(command, script).decision
}

// The first path word of a cd, pushd or git -C argument list, quotes removed.
// A leading option (cd -P) is skipped.
function firstPathWord(text) {
  const match = text.match(/^\s*(?:-[-\w]+\s+)*(?:"([^"]*)"|'([^']*)'|([^\s;&|()]+))/)

  return match ? (match[1] ?? match[2] ?? match[3]) : ""
}

// A directory word against the directory it is read from: ~ expands, a relative path joins the base.
// With no base to join, a relative path resolves to nothing, which stands for an unknown directory.
function resolveDir(base, target) {
  const expanded = target === "~" || target.startsWith("~/") ? homedir() + target.slice(1) : target

  if (isAbsolute(expanded)) return expanded

  return base ? join(base, expanded) : ""
}

// True when git in the directory belongs to a repo that commits straight to main, worktrees included.
function dirCommitsToMain(dir) {
  if (!dir) return false
  const result = spawnSync("git", ["-C", dir, "rev-parse", "--path-format=absolute", "--git-common-dir"], { encoding: "utf8" })

  return result.status === 0 && DIRECT_TO_MAIN_GIT_DIRS.has(result.stdout.trim())
}

// Between git and push only a single leading -C <dir> is followed.
// Any other option may point git elsewhere.
function gitOptionsAreFollowable(text) {
  const match = text.match(/.*git\s+((?:\S+\s+)*)push(?:\s|$)/)

  if (!match) return false
  const between = match[1].trim()

  return between === "" || /^-C\s+\S+$/.test(between)
}

// True when a command's text holds something the walk cannot resolve: an expansion or a heredoc.
function hasUnresolvableText(text) {
  return text.includes("$") || text.includes("`") || text.includes("<<")
}

// The text with every quoted span and backslash escape removed.
function withoutQuotedText(text) {
  let kept = ""
  let quote = ""
  let escaped = false

  for (const char of text) {
    if (escaped) escaped = false
    else if (quote) {
      if (char === quote) quote = ""
    } else if (char === "\\") escaped = true
    else if (char === "'" || char === '"') quote = char
    else kept += char
  }

  return kept
}

function isDirectory(path) {
  try {
    return statSync(path).isDirectory()
  } catch {
    return false
  }
}

// Reads the command one simple command at a time, in order, so each git is judged where it runs.
// A cd or pushd moves the directory for the rest of the command.
// Quotes and backslashes keep their text in one command, and ( ) scope a cd to its subshell.
// A construct it cannot follow marks the rest untracked, and every git after it counts as outside.
// Returns how many commands match the pattern and how many of those run outside volley-ai and office.
// hooks/git-guards.py Walk is the twin: change them together.
export function walkCommands(command, pattern, workingDirectory) {
  let dir = workingDirectory ?? ""
  let seg = ""
  let quote = ""
  let matched = 0
  let outside = 0
  let untracked = false
  let terminator = ""
  let terminatorNext = ""
  let previousTerminator = ""
  const savedDirs = []

  const changeDirectory = (text, cdWord) => {
    const backgrounded = terminator === "&" && terminatorNext !== "&"

    if (previousTerminator === "|" || terminator === "|" || backgrounded || hasUnresolvableText(text)) {
      untracked = true

      return
    }
    const moved = resolveDir(dir, firstPathWord(text.slice(text.indexOf(cdWord) + cdWord.length)) || homedir())

    // A directory that does not exist means the cd failed, and the next command ran where it was.
    dir = moved && isDirectory(moved) ? moved : ""
  }

  const consume = () => {
    const text = seg
    seg = ""
    const firstWord = text.trim().split(/\s+/)[0]

    if (UNTRACKED_FIRST_WORDS.has(firstWord) || firstWord.includes("=") || withoutQuotedText(text).includes("<<")) untracked = true
    const cd = text.match(/^\s*(cd|pushd)(?:\s|$)/)

    if (cd) {
      changeDirectory(text, cd[1])
      previousTerminator = terminator

      return
    }
    previousTerminator = terminator
    if (!pattern.test(text)) return
    matched += 1

    let gitDir = dir
    const withC = text.match(/.*git\s+-C\s+(.*)/)

    if (withC) {
      const target = firstPathWord(withC[1])
      gitDir = hasUnresolvableText(target) ? "" : resolveDir(dir, target)
    }
    const hasSecondDirectoryOption = (text.match(/\s-C\s/g) ?? []).length > 1

    if (untracked || REDIRECTED_GIT.test(text) || !gitOptionsAreFollowable(text) || hasSecondDirectoryOption || !dirCommitsToMain(gitDir)) outside += 1
  }

  for (let position = 0; position < command.length; position += 1) {
    const char = command[position]

    if (quote) {
      seg += char
      if (char === quote) quote = ""
      continue
    }
    terminator = char
    terminatorNext = command[position + 1] ?? ""

    if (char === "'" || char === '"') {
      quote = char
      seg += char
    } else if (char === "\\") {
      seg += char + (command[position + 1] ?? "")
      position += 1
    } else if (";&|\n".includes(char)) {
      consume()
    } else if (char === "(") {
      // name() defines a function whose body runs later, somewhere the walk does not look.
      if (/^\s*[A-Za-z_][A-Za-z0-9_]*\s*$/.test(seg) && command[position + 1] === ")") untracked = true
      consume()
      savedDirs.push(dir)
    } else if (char === ")") {
      consume()
      if (savedDirs.length > 0) dir = savedDirs.pop()
    } else {
      seg += char
    }
  }

  // A quote left open swallowed the rest of the command, so what ran after it is unknown.
  if (quote) untracked = true
  terminator = ""
  terminatorNext = ""
  consume()

  return { matched, outside }
}

// A push to main or master that runs outside volley-ai and office, by the repo each git targets.
export function pushToGameMain(command, workingDirectory, script = RULES_SCRIPT) {
  if (!commandRules(command, script)?.push_main) return false

  const { matched, outside } = walkCommands(command, PUSH_TO_MAIN, workingDirectory)

  // A push the walk did not find (an unbalanced quote) is not vouched for.
  return outside > 0 || matched === 0
}

export default Plugin.define({
  id: "git-guards",
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      if (event.tool !== "bash") return
      const command = event.input?.command

      if (typeof command !== "string" || command.length === 0) return

      // block-direct-push-to-main everywhere except volley-ai and office, which commit straight to main.
      if (pushToGameMain(command, event.cwd ?? context.directory ?? process.cwd())) {
        throw new Error(
          "Direct push to main/master is blocked outside volley-ai and office. Push to a feature branch and land via PR."
        )
      }

      // "ask" has no OpenCode primitive here: opencode.json permissions prompt for it.
      const verdict = deleteVerdict(command)

      if (verdict.decision === "deny") throw new Error(verdict.reason)
    })
  },
})
