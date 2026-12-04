import assert from "node:assert/strict"
import { describe, it } from "node:test"

import { checkEvent } from "../em-dash.js"

// Built from codes so this file itself passes the em-dash write guard.
const EM = String.fromCharCode(0x2014)
const DASH = " " + "-" + " "

function bash(command) {
  return { tool: "bash", input: { command } }
}

function write(path, content) {
  return { tool: "write", input: { path, content } }
}

const CASES = [
  ["allow", "stdin dash after a flag feeding a heredoc", bash(`python3 -I${DASH}notes.md <<'EOF'\nx = 1\nEOF\ngit commit -m 'tidy the hook'`)],
  ["allow", "stdin dash after a flag before a commit", bash(`git diff | git apply -p1${DASH}&& git commit -m 'apply patch'`)],
  ["allow", "stdin dash as a body file", bash(`cat body | gh pr edit 12 --body-file -`)],
  ["allow", "clean commit message", bash(`git commit -s -m 'art: crop the wall to its paint'`)],
  ["allow", "hyphenated words in a commit", bash(`git commit -m 'single-screen garden'`)],
  ["allow", "arrow in markdown", write("notes.md", "load -> save")],
  ["allow", "spaced hyphen in code", write("tool.gd", `var x = a${DASH}b`)],
  ["allow", "spaced hyphen inside an inline code span", write("notes.md", `bans the pattern \`word${DASH}word\` in prose`)],
  ["allow", "spaced hyphen inside a fenced block", write("notes.md", `Run it:\n\`\`\`\nseq 1 10 | sort -n${DASH}\n\`\`\`\nDone.`)],
  ["deny", "em dash inside an inline code span", write("notes.md", `see \`a ${EM} b\``)],
  ["deny", "spaced hyphen outside a code span", write("notes.md", `run \`ls\`${DASH}then stop`)],
  ["allow", "bullet inside a blockquote", write("notes.md", `>${DASH}moved the wall\n>${DASH}painted the lawn`)],
  ["allow", "bullet inside a nested blockquote", write("notes.md", `> >${DASH}moved the wall`)],
  ["allow", "blockquoted bullet in a heredoc before a commit", bash(`python3${DASH}<<'EOF'\ntext = ">${DASH}moved the wall\\n>${DASH}painted the lawn"\nEOF\ngit commit -m 'tidy the notes'`)],
  ["deny", "spaced hyphen inside a blockquoted bullet", write("notes.md", `>${DASH}the wall${DASH}it floats`)],
  ["deny", "spaced hyphen after a quote mark mid-line", write("notes.md", `the wall >${DASH}it floats`)],
  ["deny", "spaced hyphen in an escaped blockquoted bullet", bash(`git commit -m '>${DASH}the wall${DASH}it floats'`)],
  ["deny", "spaced hyphen in a commit message", bash(`git commit -m 'fix the wall${DASH}it floats'`)],
  ["deny", "spaced hyphen in a PR title", bash(`gh pr create --title 'Garden${DASH}painted' --body x`)],
  ["deny", "spaced hyphen redirected into markdown", bash(`printf 'a${DASH}b' > notes.md`)],
  ["deny", "spaced hyphen written to markdown", write("notes.md", `the wall${DASH}it floats`)],
  ["deny", "em dash in a commit message", bash(`git commit -m 'wall ${EM} floats'`)],
]

describe("em-dash guard", () => {
  for (const [want, label, event] of CASES) {
    it(label, () => {
      const got = checkEvent(event) ? "deny" : "allow"

      assert.equal(got, want, label)
    })
  }
})
