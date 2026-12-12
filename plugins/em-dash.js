// Em-dash / spaced-hyphen prose guard, ported from em-dash-pre-tool.sh.
// Bans U+2014 and the spaced-hyphen prose connector ( word - word ) on every
// prose surface. Per feedback_no_em_dashes.
//
// Tool scanning, mirroring the Claude hook:
//   - bash: a command can legitimately CONTAIN an em dash as a search pattern,
//     so scan ONLY commands that write prose to a permanent surface (commit
//     message, PR create/edit, redirect/heredoc into a text file). Otherwise skip.
//     A heredoc body fed to an interpreter or a code file is code, not prose.
//   - edit: scan only the written side (newString), never oldString (matching a
//     dash to remove it is the cure, not the violation).
//   - write: scan the content.
//   - Linear/PR text MCP tools: scan their text args in full.

import { Plugin } from "@opencode/plugin"

const EM = "—"
const SPACED_HYPHEN = /[^ ] - (?!>)[^ ]/

// Commands that write prose to a permanent surface get both checks.
const PROSE_CMD =
  /(^|[;&|\s])(git commit|gcmsg|gc(f|x|d|h|r|t|i|st|pf|bd|v)!?)(\s|$)|gh pr (create|edit)|>>?\s*[^\s]*\.(md|txt)(\s|$)/

// Code redirects and heredocs only carry the em-dash check.
const CODE_REDIRECT = />>?\s*[^\s]*\.(gd|tres|tscn|cfg|json|yml|yaml|sh|py)|<</

const CODE_FILE = /\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|uid|py|js|ts|awk|toml|ini)$/i

const EM_REASON =
  "U+2014 (em dash) detected in tool input. The em dash is banned on every surface per feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."
const HYPHEN_REASON =
  "Spaced-hyphen prose connector detected. A hyphen used as prose punctuation is banned per feedback_no_em_dashes. Replace with a comma, semicolon, period, or parentheses, then retry."

function isCodeFile(path) {
  return CODE_FILE.test(path)
}

// Inline code spans and fenced blocks are code, not prose, so the hyphen check skips them.
function stripMarkdownCode(text) {
  return String(text).replace(/```[\s\S]*?```/g, "").replace(/`[^`]*`/g, "code")
}

// A bullet inside a blockquote is a list marker, not prose.
function stripQuotedBullets(text) {
  return String(text).replace(/(^|\n|\\n|["'])([ \t]*>)+[ \t]+-[ \t]/g, "$1")
}

// A lone dash after a flag (python3 -) is shell syntax, not prose.
function stripShellDashes(text) {
  return String(text)
    .replace(/(^|\s)(-[a-zA-Z0-9-]+)\s+-(\s|$)/g, "$1$2$3")
    .replace(/(^|\s)-\s*(<|\||$)/g, "$1$2")
}

// A heredoc fed to an interpreter (python3 - <<EOF) or redirected into a code file
// (cat > tool.gd <<EOF) carries code, so its body leaves the prose checks.
// A shell heredoc (bash <<EOF) can hold a commit, so its body stays.
// A line opening two heredocs keeps both bodies.
const CODE_INTERPRETER = /^(python[0-9.]*|node|deno|bun|awk|gawk|mawk|perl|ruby|jq|sed|godot[\w.-]*)$/
const CODE_TARGET = />>?\s*[^\s]*\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|py|js|ts|awk|toml|ini)([\s);]|$)/
const HEREDOC_OPEN = /(^|[^<])<<-?\s*["']?([A-Za-z_][A-Za-z0-9_]*)["']?/

function stripCodeHeredocs(text) {
  const kept = []
  let delimiter = ""
  for (const line of String(text).split("\n")) {
    if (delimiter) {
      if (line.trim() === delimiter) {
        delimiter = ""
        kept.push(line)
      }
      continue
    }
    kept.push(line)
    const open = line.match(HEREDOC_OPEN)
    if (!open) continue
    if ((line.match(/(^|[^<])<<[^<]/g) ?? []).length !== 1) continue
    const segment = line.slice(0, line.indexOf("<<")).split(/[;&|({]/).pop()
    const words = segment.trim().split(/\s+/).filter((word) => !word.includes("="))
    const first = (words[0] ?? "").split("/").pop()
    if (CODE_INTERPRETER.test(first) || CODE_TARGET.test(line)) delimiter = open[2]
  }
  return kept.join("\n")
}

function checkScan(scan, skipHyphen) {
  if (typeof scan !== "string" || scan.length === 0) return null
  if (scan.includes(EM)) return EM_REASON
  if (skipHyphen) return null
  if (SPACED_HYPHEN.test(stripQuotedBullets(scan))) return HYPHEN_REASON
  return null
}

export function checkEvent(event) {
  const args = event.input ?? {}

  if (event.tool === "bash") {
    const cmd = typeof args.command === "string" ? args.command : ""
    if (!cmd) return null
    const prose = stripCodeHeredocs(cmd)
    if (PROSE_CMD.test(prose)) {
      return checkScan(cmd, true) ?? checkScan(stripShellDashes(prose), false)
    }
    if (CODE_REDIRECT.test(cmd)) return checkScan(cmd, true)
    return null
  }

  if (event.tool === "edit" || event.tool === "write") {
    const raw =
      event.tool === "edit"
        ? String(args.newString ?? args.new_string ?? "")
        : String(args.content ?? "")
    const path = String(args.path ?? args.filePath ?? "")
    const em = checkScan(raw, true)
    if (em) return em
    if (isCodeFile(path)) return null
    return checkScan(stripMarkdownCode(raw), false)
  }

  if (/linear/i.test(event.tool) || /pr|issue|comment/i.test(event.tool)) {
    const scan = [args.body, args.description, args.title, args.content]
      .filter((value) => typeof value === "string")
      .join("\n")
    return checkScan(scan, false)
  }

  return null
}

export default Plugin.define({
  id: "em-dash",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      const reason = checkEvent(event)
      if (reason) throw new Error(reason)
    })
  },
})
