// Em-dash and spaced-hyphen prose guard, ported from em-dash-pre-tool.sh.
// It bans U+2014 and the spaced-hyphen prose connector ( word - word ) on every prose surface, per feedback_no_em_dashes.
// A bash command can legitimately contain an em dash as a search pattern, so only commands that write prose to a permanent surface are scanned.
// Those are a commit message, a PR create or edit, and a redirect or heredoc into a text file.
// An edit scans only the written side (newString), because matching a dash to remove it is the cure, not the violation.
// A write scans its content, and the Linear and PR text MCP tools have their text arguments scanned in full.

import { Plugin } from "@opencode/plugin"

const EM = "—"
const SPACED_HYPHEN = /[^ ] - (?!>)[^ ]/

// Commands that write prose to a permanent surface get both checks.
const PROSE_COMMAND =
  /(^|[;&|\s])(git commit|gcmsg|gc(f|x|d|h|r|t|i|st|pf|bd|v)!?)(\s|$)|gh pr (create|edit)|>>?\s*[^\s]*\.(md|txt)(\s|$)/

// Code redirects and heredocs only carry the em-dash check.
const CODE_REDIRECT = />>?\s*[^\s]*\.(gd|tres|tscn|cfg|json|yml|yaml|sh|py)|<</

const CODE_FILE = /\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|uid|py|js|ts|awk|toml|ini|css)$/i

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

// A <script> or <style> block is code, so the hyphen check skips it.
function stripHtmlCode(text) {
  return String(text).replace(/<(script|style)(?=[\s/>]|$)(?:[^>]*>[\s\S]*?(?:<\/\1\s*>|$)|[\s\S]*$)/gi, "")
}

function proseText(path, text) {
  return /\.html?$/i.test(path) ? stripMarkdownCode(stripHtmlCode(text)) : stripMarkdownCode(text)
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

// A heredoc fed to an interpreter (python3 - <<EOF) or redirected into a code file (cat > tool.gd <<EOF) carries code.
// Its body therefore leaves the prose checks.
// A shell heredoc (bash <<EOF) can hold a commit, so its body stays, and a line opening two heredocs keeps both bodies.
const CODE_INTERPRETER = /^(python[0-9.]*|node|deno|bun|awk|gawk|mawk|perl|ruby|jq|sed|godot[\w.-]*)$/
const CODE_TARGET = />>?\s*[^\s]*\.(gd|tscn|tres|cfg|json|yml|yaml|sh|gdshader|py|js|ts|awk|toml|ini)([\s);]|$)/
const HEREDOC_OPEN = /(^|[^<])<<-?\s*["']?([A-Za-z_][A-Za-z0-9_]*)["']?/

// An interpreter counts only where a command starts, so a message that merely names one stays prose.
const INTERPRETER = CODE_INTERPRETER.source.slice(1, -1)
const COMMAND_START = String.raw`(?:^|[;&|({\n])[ \t]*(?:[A-Za-z_]\w*=[^ \t\n;&|]*[ \t]+|timeout[ \t]+[0-9a-z.]+[ \t]+)*(?:[^ \t\n;&|'"]*/)?`
const FLAGS = String.raw`(?:[ \t]+-[^ \t\n'"]+)*`
const QUOTED = String.raw`(?:'[^']*'|"(?:\\.|[^"\\])*")`
const STDIN_DASH = new RegExp(String.raw`(${COMMAND_START}${INTERPRETER}${FLAGS})[ \t]+-(?=[ \t\n]|$)`, "g")
const INLINE_SCRIPT = new RegExp(String.raw`(${COMMAND_START}${INTERPRETER}${FLAGS}[ \t]+-[A-Za-z]*[ce][ \t]+)${QUOTED}`, "g")
const FILTER_PROGRAM = new RegExp(String.raw`(${COMMAND_START}(?:jq|awk|gawk|mawk)${FLAGS}[ \t]+)'[^']*'`, "g")
const ARITHMETIC = /\$\(\((?:[^()\n]|\((?:[^()\n]|\([^()\n]*\))*\))*\)\)/g

// The code a command carries outside heredocs: stdin dashes, inline scripts and arithmetic.
function stripShellCode(command) {
  return command
    .replace(STDIN_DASH, "$1")
    .replace(INLINE_SCRIPT, "$1code")
    .replace(FILTER_PROGRAM, "$1code")
    .replace(ARITHMETIC, "code")
}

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
    const command = typeof args.command === "string" ? args.command : ""
    if (!command) return null
    const prose = stripCodeHeredocs(command)
    if (PROSE_COMMAND.test(prose)) {
      return checkScan(command, true) ?? checkScan(stripShellDashes(stripShellCode(prose)), false)
    }
    if (CODE_REDIRECT.test(command)) return checkScan(command, true)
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
    return checkScan(proseText(path, raw), false)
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
  async setup(context) {
    await context.tool.hook("execute.before", (event) => {
      const reason = checkEvent(event)
      if (reason) throw new Error(reason)
    })
  },
})
