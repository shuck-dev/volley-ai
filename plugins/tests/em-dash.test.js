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

function edit(path, newString) {
  return { tool: "edit", input: { path, newString } }
}

const DIAL_EDIT = [
  `python3${DASH}<<'EOF'`,
  "from pathlib import Path",
  "p = Path('scripts/feeder/feeder_dial.gd')",
  `p.write_text(p.read_text().replace('old', 'return float(value${DASH}1) / float(maxi(highest${DASH}1, 1))'))`,
  "EOF",
].join("\n")

const MISFIRE = [
  `edit() { python3${DASH}"$1" <<'E'`,
  `to_home = _home${DASH}body.global_position`,
  `face(_home.x${DASH}body.global_position.x)`,
  "E",
  "}",
  "edit walker && git commit -s -m 'refactor: set the depth on a step'",
].join("\n")

const CASES = [
  ["allow", "stdin dash before a quoted argument, gdscript in the heredoc", bash(MISFIRE)],
  ["deny", "spaced hyphen in a commit after that heredoc", bash(`${MISFIRE}\ngit commit -s -m 'fix the dog${DASH}it floats'`)],
  ["allow", "stdin dash before a word argument", bash(`python3 -I${DASH}walker <<'E'\nx = 1\nE\ngit commit -m 'tidy'`)],
  ["deny", "prose before an interpreter heredoc on one line", bash(`git commit -m 'drop node${DASH}slow' && node${DASH}a <<'E'\nx = 1\nE`)],
  ["deny", "commit body line starting with an interpreter", bash(`git commit -m 'fix: the bar\n\npython${DASH}it was slow'`)],
  ["deny", "commit body line starting with godot", bash(`git commit -m 'fix: the bar\n\ngodot-scene${DASH}now parses'`)],
  ["deny", "interpreter after a parenthesis in a commit", bash(`git commit -m 'move it (node${DASH}not resource)'`)],
  ["deny", "interpreter line in a commit heredoc", bash(`git commit -F - <<'EOF'\nfix: the bar\n\nnode${DASH}the rest follows.\nEOF`)],
  ["deny", "interpreter cell in a PR body table", bash(`gh pr create --title x --body '| tool | use |\n| jq${DASH}filters |'`)],
  ["deny", "interpreter line in a PR body heredoc", bash(`gh pr create --title x --body "$(cat <<'EOF'\ndeno${DASH}removed\nEOF\n)"`)],
  ["deny", "interpreter line in a markdown heredoc", bash(`cat > notes.md <<'EOF'\nruby${DASH}the old language\nEOF`)],
  ["deny", "interpreter named inside a commit message", bash(`git commit -m 'drop python${DASH}it was slow'`)],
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
  ["allow", "arithmetic in a python heredoc editing gdscript", bash(DIAL_EDIT)],
  ["allow", "arithmetic in a python heredoc before a commit", bash(`${DIAL_EDIT}\ngit add scripts/feeder/feeder_dial.gd && git commit -s -m 'feat: scale the dial'`)],
  ["allow", "arithmetic in a heredoc written to a code file before a commit", bash(`cat > tool.gd <<'EOF'\nvar span = maxi(items.size()${DASH}1, 0)\nEOF\ngit commit -m 'add the tool'`)],
  ["allow", "arithmetic in a node heredoc before a PR", bash(`node <<'EOF'\nconst n = Math.max(a.length${DASH}1, 0)\nEOF\ngh pr create --title 'feat: count' --body 'adds the count'`)],
  ["deny", "em dash in a python heredoc before a commit", bash(`python3${DASH}<<'EOF'\nx = 'a ${EM} b'\nEOF\ngit commit -m 'tidy'`)],
  ["deny", "spaced hyphen in a commit after a python heredoc", bash(`${DIAL_EDIT}\ngit commit -m 'fix the bar${DASH}it was wrong'`)],
  ["deny", "spaced hyphen in a commit message heredoc", bash(`git commit -s -m "$(cat <<'EOF'\nfix: the bar${DASH}it was wrong\nEOF\n)"`)],
  ["deny", "spaced hyphen in a heredoc written to markdown", bash(`cat > notes.md <<'EOF'\nthe wall${DASH}it floats\nEOF`)],
  ["deny", "spaced hyphen in a commit inside a shell heredoc", bash(`bash <<'EOF'\ngit commit -m 'fix the bar${DASH}it was wrong'\nEOF`)],
  ["deny", "spaced hyphen in a double-quoted commit message", bash(`git commit -m "fix the bar${DASH}it was wrong"`)],
  ["deny", "spaced hyphen in a PR body", bash(`gh pr create --title "feat: bar" --body "a${DASH}b"`)],
  ["deny", "spaced hyphen in a commit message", bash(`git commit -m 'fix the wall${DASH}it floats'`)],
  ["deny", "spaced hyphen in a PR title", bash(`gh pr create --title 'Garden${DASH}painted' --body x`)],
  ["deny", "spaced hyphen redirected into markdown", bash(`printf 'a${DASH}b' > notes.md`)],
  ["deny", "spaced hyphen written to markdown", write("notes.md", `the wall${DASH}it floats`)],
  ["deny", "em dash in a commit message", bash(`git commit -m 'wall ${EM} floats'`)],
  ["allow", "subtraction inside an html script", write("page.html", `<p>Hello</p>\n<script>\nconst w = width${DASH}margin.right\n</script>\n<p>Bye</p>`)],
  ["allow", "subtraction inside an uppercase html script with attributes", write("page.htm", `<SCRIPT type="module">\nconst w = a${DASH}b\n</SCRIPT>`)],
  ["allow", "subtraction inside an html style block", write("page.html", `<style>\n.a { width: calc(100%${DASH}8px); }\n</style>`)],
  ["allow", "subtraction in two html script blocks around prose", write("page.html", `<script>x = a${DASH}b</script>\n<p>Middle</p>\n<script>y = c${DASH}d</script>`)],
  ["deny", "spaced hyphen in html visible text", write("page.html", `<p>the wall${DASH}it floats</p>`)],
  ["deny", "spaced hyphen in html text between script blocks", write("page.html", `<script>x = a${DASH}b</script>\n<p>the wall${DASH}it floats</p>`)],
  ["deny", "em dash inside an html script", write("page.html", `<script>\nconst s = "a ${EM} b"\n</script>`)],
  ["deny", "em dash in html visible text", write("page.html", `<p>the wall ${EM} it floats</p>`)],
  ["deny", "spaced hyphen after a look-alike custom element", write("page.html", `<style-card>x</style-card><p>the wall${DASH}it floats</p>`)],
  ["deny", "spaced hyphen after a script-prefixed element", write("page.html", `<scripty>x</scripty><p>the wall${DASH}it floats</p>`)],
  ["allow", "a prefix closer does not end a script", write("page.html", `<script>x</scriptx> a${DASH}b</script>`)],
  ["allow", "subtraction in an unclosed script strips to the end", write("page.html", `<p>Hi</p>\n<script>\nconst w = a${DASH}b`)],
  ["allow", "subtraction in a script closed with a spaced closer", write("page.html", `<script>x = a${DASH}b</script >`)],
  ["deny", "spaced hyphen after a spaced closer", write("page.html", `<script>x = a${DASH}b</script >\n<p>the wall${DASH}it floats</p>`)],
  ["allow", "subtraction in an uppercase HTML path", write("PAGE.HTML", `<script>x = a${DASH}b</script>`)],
  ["deny", "spaced hyphen in an uppercase HTML path", write("PAGE.HTML", `<p>the wall${DASH}it floats</p>`)],
  ["allow", "calc subtraction in an uppercase CSS path", write("STYLE.CSS", `.a { width: calc(100%${DASH}8px); }`)],
  ["deny", "bare script fragment in an html edit is prose", edit("page.html", `const w = width${DASH}margin.right`)],
  ["allow", "script block inside an html edit", edit("page.html", `<script>const w = a${DASH}b</script>`)],
  ["allow", "calc subtraction in a css file", write("style.css", `.a { width: calc(100%${DASH}8px); }`)],
  ["deny", "em dash in a css file", write("style.css", `/* a ${EM} b */`)],
]

describe("em-dash guard", () => {
  for (const [want, label, event] of CASES) {
    it(label, () => {
      const got = checkEvent(event) ? "deny" : "allow"

      assert.equal(got, want, label)
    })
  }
})
