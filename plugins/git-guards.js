// Git and shell command guards for cases too complex for opencode.json permission patterns.
// Simple deny rules, such as gh pr merge, gh release delete, git rebase and git branch -D, live in opencode.json.
// A guard that cannot parse its input fails open and does not throw.

import { spawnSync } from "node:child_process"
import { statSync } from "node:fs"
import { homedir } from "node:os"
import { isAbsolute, join } from "node:path"

import { Plugin } from "@opencode/plugin"

const VOLLEY_AI_TOPLEVEL = "/home/josh/gamedev/volley-ai"
const PUSH_TO_MAIN = /git\s+(?:[^;&|]*\s)?push\s+(?:-u\s+)?\S*\s+(?:main|master)(?:\s|$|[;&|<>)"'])|xargs\s+(?:[^;&|]*\s)?git\s+(?:[^;&|]*\s)?push/

// A command starting with one of these is run by something the walk cannot follow.
const UNTRACKED_FIRST_WORDS = new Set(
  "{ } if then else elif fi while until do done for case esac ! time command builtin exec eval sh bash zsh dash env xargs popd sudo nohup coproc select function export source . alias declare typeset readonly local".split(" ")
)

// A git that takes its repository from somewhere other than its directory or its one -C.
const REDIRECTED_GIT = /GIT_DIR=|GIT_WORK_TREE=|(^|\s)env(\s|$)|xargs|\s-c|--git-dir|--work-tree/

// Scratch files Claude will not commit carry zz in the name, and an rm of those alone is allowed.
// Anything the parse cannot vouch for, such as quotes, variables, braces or unknown flags, is not a zz rm, so it falls to the old checks.
const RM_TOKEN = /(^|[\s&|;`($\\/])rm(\s|$)/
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

// "only": the line holds at least one rm and every rm is a zz rm, with nothing else on it.
// "mixed": every rm is a zz rm but another command shares the line.
// "other": no rm, or some rm is not a zz rm (the checks after it decide).
// hooks/git-guards.sh zz_rm_check is the twin: change them together.
function zzRmStatus(command) {
  let found = false
  let mixed = false
  for (const seg of command.split(/[;&|`()\n]/)) {
    if (/^\s*$/.test(seg)) continue
    const unquoted = seg.replace(/'[^']*'/g, "").replace(/"[^"]*"/g, "")

    if (/^\s*rm(\s|$)/.test(seg) || RM_TOKEN.test(unquoted)) {
      if (!isZzRmSegment(seg)) return "other"
      found = true
    } else {
      mixed = true
    }
  }
  if (!found) return "other"

  return mixed ? "mixed" : "only"
}

// A deleter is a word: rm, rmdir, unlink, shred or find's -delete, so rmdir and a commit message that says rm ask too.
const DELETER_WORD = /(^|[^A-Za-z0-9_])(rm|rmdir|unlink|shred)([^A-Za-z0-9_]|$)|(^|[^A-Za-z0-9_-])-delete([^A-Za-z0-9_-]|$)/
const CHAINED = /(&&|\|\||;|\||`|\$\()/

// Other deleters only ask, never deny: git clean, rsync that removes files, a move into /dev/null, and inline code that deletes.
// Inline code lives inside quotes, so it is read from the raw text.
// The other three read commandWords: quoted strings removed, except a quoted single bare word (git "clean", "rsync"), which keeps its text.
// A commit message or a grep pattern is quoted data, so it never counts as a command.
// hooks/git-guards.sh other_deleter_named is the twin: change them together.
const INLINE_DELETE = /(^|[^A-Za-z0-9_])(os\.(remove|unlink|rmdir|removedirs)|shutil\.rmtree)([^A-Za-z0-9_]|$)|\.(rm|rmdir|unlink)(Sync)?\s*\(|(^|[^A-Za-z0-9_.])(rm|rmdir|unlink)Sync\s*\(/
const RSYNC_WORD = /(^|[^A-Za-z0-9_])rsync([^A-Za-z0-9_]|$)/
const RSYNC_DELETE = /(^|\s)--(del|delete[a-z-]*|remove-(source|sent)-files)([=\s]|$)/
const MOVE_TO_NULL = /(^|[^A-Za-z0-9_])mv\s+([^;&|]*\s)?\/dev\/null([^A-Za-z0-9_/.-]|$)/
// bash, sh, zsh or dash with -c (also clustered, as in -lc) runs a string, and so does eval.
// So does a pipe into a shell (optionally behind sudo), and a here-string or heredoc fed to one.
const NESTED_SHELL = /(^|[^A-Za-z0-9_])(bash|sh|zsh|dash)\s+([^;&|]*\s)?-[a-zA-Z]*c[a-zA-Z]*(\s|$)|(^|[^A-Za-z0-9_])eval([^A-Za-z0-9_]|$)|(^|[^|])\|\s*(sudo\s+([^;&|]*\s)?)?([^\s;&|]*\/)?(bash|sh|zsh|dash)([^A-Za-z0-9_./-]|$)|(^|[^A-Za-z0-9_])(bash|sh|zsh|dash)(\s[^;&|<]*)?<</
// Between git and clean only git's own options may stand: -C dir, -c key=value, or a --flag.
const GIT_CLEAN = /(^|[^A-Za-z0-9_])git\s+(((-C|-c)\s+\S+|--?[A-Za-z][A-Za-z-]*(=\S+)?)\s+)*clean(\s|$)/

function removeQuotedContent(command) {
  return command
    .replace(/"([A-Za-z0-9_./\\=-]+)"/g, "$1")
    .replace(/'([A-Za-z0-9_./\\=-]+)'/g, "$1")
    .replace(/'[^']*'/g, "")
    .replace(/"[^"]*"/g, "")
    .replace(/\\/g, "")
}

// True when git clean's arguments hold a dry-run flag.
// The word after -e or --exclude is a pattern, and the rest of a cluster after e is too, so a -n there is not a flag.
function argsHaveDryRun(args) {
  let skip = false

  for (const word of args.trim().split(/\s+/)) {
    if (skip) {
      skip = false
      continue
    }
    if (word === "--dry-run") return true
    if (word === "--exclude") skip = true
    if (word.startsWith("--") || !word.startsWith("-")) continue

    for (let index = 1; index < word.length; index += 1) {
      if (word[index] === "n") return true

      if (word[index] === "e") {
        if (index + 1 === word.length) skip = true
        break
      }
    }
  }

  return false
}

function otherDeleterNamed(command, quoteFree) {
  if (INLINE_DELETE.test(command) || INLINE_DELETE.test(quoteFree)) return true
  const words = removeQuotedContent(command)

  if (MOVE_TO_NULL.test(words)) return true
  // A nested shell string is code the checks above cannot read, whatever quotes hold it, so it asks.
  if (NESTED_SHELL.test(words)) return true
  if (RSYNC_WORD.test(words) && RSYNC_DELETE.test(words)) return true

  // A git clean runs for real when its segment holds no dry-run flag.
  return words.split(/[;&|`()\n]/).some((seg) => {
    const match = GIT_CLEAN.exec(seg)

    return match !== null && !argsHaveDryRun(seg.slice(match.index + match[0].length))
  })
}

// What the rm guard decides for a command: "allow" (zz scratch rm only), "ask", "deny" or "none" (no deleting command named).
// OpenCode has no return-an-ask primitive, so the plugin acts on "deny" alone and leaves "ask" to opencode.json permissions.
// hooks/git-guards.sh makes the same decisions: change them together.
export function rmDecision(command) {
  const status = zzRmStatus(command)

  if (status === "only") return "allow"
  if (status === "mixed") return "ask"
  // The chained-rm deny reads an unquoted rm token, since quoted strings are data there.
  // Whether any deleting command is named at all is read from the raw text, so a quote or backslash cannot hide it.
  const unquoted = command.replace(/'[^']*'/g, "").replace(/"[^"]*"/g, "")
  const quoteFree = command.replace(/['"\\]/g, "")

  if (!DELETER_WORD.test(command) && !DELETER_WORD.test(quoteFree)) return otherDeleterNamed(command, quoteFree) ? "ask" : "none"
  // Chained/piped: a separator, subshell, or newline alongside an unquoted rm.
  if (RM_TOKEN.test(unquoted) && (command.includes("\n") || CHAINED.test(command))) return "deny"
  // Recursive AND force, any spelling, read with the quotes removed so a quoted rm or a -c string counts.
  // A flag starts its own word, so a dash inside a filename is not one.
  const recursive = /(^|\s)(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)(\s|$)/.test(quoteFree)
  const force = /(^|\s)(-[a-zA-Z]*f[a-zA-Z]*|--force)(\s|$)/.test(quoteFree)

  return recursive && force ? "deny" : "ask"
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

// git runs in a directory: only a toplevel that is exactly volley-ai counts.
// An unknown directory is outside, and so is a clone that merely carries the name.
function dirIsVolleyAi(dir) {
  if (!dir) return false
  const result = spawnSync("git", ["-C", dir, "rev-parse", "--show-toplevel"], { encoding: "utf8" })

  return result.status === 0 && result.stdout.trim() === VOLLEY_AI_TOPLEVEL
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
// Returns how many commands match the pattern and how many of those run outside volley-ai.
// hooks/git-guards.sh walk_commands is the twin: change them together.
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

    if (UNTRACKED_FIRST_WORDS.has(firstWord) || firstWord.includes("=") || text.includes("<<")) untracked = true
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

    if (untracked || REDIRECTED_GIT.test(text) || !gitOptionsAreFollowable(text) || hasSecondDirectoryOption || !dirIsVolleyAi(gitDir)) outside += 1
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

// A push to main or master that runs outside volley-ai, by the repo each git targets.
export function pushToGameMain(command, workingDirectory) {
  if (!PUSH_TO_MAIN.test(command)) return false

  const { matched, outside } = walkCommands(command, PUSH_TO_MAIN, workingDirectory)

  // A gate match the walk found no push for (an unbalanced quote) is not vouched for.
  return (outside > 0 || matched === 0) && !/(?:--force|--delete)/.test(command)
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

      // "ask" has no OpenCode primitive here: opencode.json permissions prompt for it.
      if (rmDecision(command) === "deny") {
        const reason = command.includes("\n") || CHAINED.test(command)
          ? "rm is chained with other commands (a separator, subshell, or newline is present). A chained rm hides what it deletes in a line that is hard to review. Run the rm on its own, in a separate step."
          : "Recursive force-delete (rm -rf) is not run unattended. A Godot or Python cache clears with /home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh or clear-pycache.sh and the worktree path. Otherwise remove a directory's contents in a reviewed step, or ask Josh."

        throw new Error(reason)
      }
    })
  },
})
