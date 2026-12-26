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
  ["allow", "gdscript heredoc when stdin dash precedes quoted argument", bash(MISFIRE)],
  ["deny", "commit with spaced hyphen when it follows that heredoc", bash(`${MISFIRE}\ngit commit -s -m 'fix the dog${DASH}it floats'`)],
  ["allow", "heredoc when stdin dash precedes word argument", bash(`python3 -I${DASH}walker <<'E'\nx = 1\nE\ngit commit -m 'tidy'`)],
  ["deny", "prose when it precedes interpreter heredoc on one line", bash(`git commit -m 'drop node${DASH}slow' && node${DASH}a <<'E'\nx = 1\nE`)],
  ["deny", "commit body when line starts with python", bash(`git commit -m 'fix: the bar\n\npython${DASH}it was slow'`)],
  ["deny", "commit body when line starts with godot", bash(`git commit -m 'fix: the bar\n\ngodot-scene${DASH}now parses'`)],
  ["deny", "commit message when node follows parenthesis", bash(`git commit -m 'move it (node${DASH}not resource)'`)],
  ["deny", "commit heredoc when line starts with node", bash(`git commit -F - <<'EOF'\nfix: the bar\n\nnode${DASH}the rest follows.\nEOF`)],
  ["deny", "pr body table when cell starts with jq", bash(`gh pr create --title x --body '| tool | use |\n| jq${DASH}filters |'`)],
  ["deny", "pr body heredoc when line starts with deno", bash(`gh pr create --title x --body "$(cat <<'EOF'\ndeno${DASH}removed\nEOF\n)"`)],
  ["deny", "markdown heredoc when line starts with ruby", bash(`cat > notes.md <<'EOF'\nruby${DASH}the old language\nEOF`)],
  ["deny", "commit message when it names python mid line", bash(`git commit -m 'drop python${DASH}it was slow'`)],
  ["allow", "stdin dash when it follows flag that feeds heredoc", bash(`python3 -I${DASH}notes.md <<'EOF'\nx = 1\nEOF\ngit commit -m 'tidy the hook'`)],
  ["allow", "stdin dash when it follows flag before commit", bash(`git diff | git apply -p1${DASH}&& git commit -m 'apply patch'`)],
  ["allow", "stdin dash when it is body file", bash(`cat body | gh pr edit 12 --body-file -`)],
  ["allow", "commit message when it has no dash", bash(`git commit -s -m 'art: crop the wall to its paint'`)],
  ["allow", "commit message when words are hyphenated", bash(`git commit -m 'single-screen garden'`)],
  ["allow", "markdown when it holds arrow", write("notes.md", "load -> save")],
  ["allow", "code file when it holds spaced hyphen", write("tool.gd", `var x = a${DASH}b`)],
  ["allow", "markdown when spaced hyphen is inside inline code span", write("notes.md", `bans the pattern \`word${DASH}word\` in prose`)],
  ["allow", "markdown when spaced hyphen is inside fenced block", write("notes.md", `Run it:\n\`\`\`\nseq 1 10 | sort -n${DASH}\n\`\`\`\nDone.`)],
  ["deny", "markdown when em dash is inside inline code span", write("notes.md", `see \`a ${EM} b\``)],
  ["deny", "markdown when spaced hyphen is outside code span", write("notes.md", `run \`ls\`${DASH}then stop`)],
  ["allow", "bullet inside blockquote", write("notes.md", `>${DASH}moved the wall\n>${DASH}painted the lawn`)],
  ["allow", "bullet inside nested blockquote", write("notes.md", `> >${DASH}moved the wall`)],
  ["allow", "commit when earlier heredoc holds blockquoted bullet", bash(`python3${DASH}<<'EOF'\ntext = ">${DASH}moved the wall\\n>${DASH}painted the lawn"\nEOF\ngit commit -m 'tidy the notes'`)],
  ["deny", "spaced hyphen inside blockquoted bullet", write("notes.md", `>${DASH}the wall${DASH}it floats`)],
  ["deny", "spaced hyphen after quote mark mid line", write("notes.md", `the wall >${DASH}it floats`)],
  ["deny", "commit when escaped blockquoted bullet holds spaced hyphen", bash(`git commit -m '>${DASH}the wall${DASH}it floats'`)],
  ["allow", "python heredoc when it edits gdscript arithmetic", bash(DIAL_EDIT)],
  ["allow", "commit when earlier python heredoc holds arithmetic", bash(`${DIAL_EDIT}\ngit add scripts/feeder/feeder_dial.gd && git commit -s -m 'feat: scale the dial'`)],
  ["allow", "commit when earlier heredoc writes arithmetic to code file", bash(`cat > tool.gd <<'EOF'\nvar span = maxi(items.size()${DASH}1, 0)\nEOF\ngit commit -m 'add the tool'`)],
  ["allow", "pr create when earlier node heredoc holds arithmetic", bash(`node <<'EOF'\nconst n = Math.max(a.length${DASH}1, 0)\nEOF\ngh pr create --title 'feat: count' --body 'adds the count'`)],
  ["deny", "commit when earlier python heredoc holds em dash", bash(`python3${DASH}<<'EOF'\nx = 'a ${EM} b'\nEOF\ngit commit -m 'tidy'`)],
  ["deny", "commit with spaced hyphen when it follows python heredoc", bash(`${DIAL_EDIT}\ngit commit -m 'fix the bar${DASH}it was wrong'`)],
  ["deny", "commit message heredoc when it holds spaced hyphen", bash(`git commit -s -m "$(cat <<'EOF'\nfix: the bar${DASH}it was wrong\nEOF\n)"`)],
  ["deny", "heredoc written to markdown when it holds spaced hyphen", bash(`cat > notes.md <<'EOF'\nthe wall${DASH}it floats\nEOF`)],
  ["deny", "commit inside shell heredoc when it holds spaced hyphen", bash(`bash <<'EOF'\ngit commit -m 'fix the bar${DASH}it was wrong'\nEOF`)],
  ["deny", "double quoted commit message when it holds spaced hyphen", bash(`git commit -m "fix the bar${DASH}it was wrong"`)],
  ["deny", "pr body when it holds spaced hyphen", bash(`gh pr create --title "feat: bar" --body "a${DASH}b"`)],
  ["deny", "single quoted commit message when it holds spaced hyphen", bash(`git commit -m 'fix the wall${DASH}it floats'`)],
  ["deny", "pr title when it holds spaced hyphen", bash(`gh pr create --title 'Garden${DASH}painted' --body x`)],
  ["deny", "redirect into markdown when text holds spaced hyphen", bash(`printf 'a${DASH}b' > notes.md`)],
  ["deny", "markdown write when it holds spaced hyphen", write("notes.md", `the wall${DASH}it floats`)],
  ["deny", "commit message when it holds em dash", bash(`git commit -m 'wall ${EM} floats'`)],
  ["allow", "html write when script subtracts", write("page.html", `<p>Hello</p>\n<script>\nconst w = width${DASH}margin.right\n</script>\n<p>Bye</p>`)],
  ["allow", "html write when uppercase script tag has attributes", write("page.htm", `<SCRIPT type="module">\nconst w = a${DASH}b\n</SCRIPT>`)],
  ["allow", "html write when style block subtracts", write("page.html", `<style>\n.a { width: calc(100%${DASH}8px); }\n</style>`)],
  ["allow", "html write when two scripts subtract around prose", write("page.html", `<script>x = a${DASH}b</script>\n<p>Middle</p>\n<script>y = c${DASH}d</script>`)],
  ["deny", "html visible text when it holds spaced hyphen", write("page.html", `<p>the wall${DASH}it floats</p>`)],
  ["deny", "html text between scripts when it holds spaced hyphen", write("page.html", `<script>x = a${DASH}b</script>\n<p>the wall${DASH}it floats</p>`)],
  ["deny", "html script when it holds em dash", write("page.html", `<script>\nconst s = "a ${EM} b"\n</script>`)],
  ["deny", "html visible text when it holds em dash", write("page.html", `<p>the wall ${EM} it floats</p>`)],
  ["deny", "html text when it follows style-card element", write("page.html", `<style-card>x</style-card><p>the wall${DASH}it floats</p>`)],
  ["deny", "html text when it follows scripty element", write("page.html", `<scripty>x</scripty><p>the wall${DASH}it floats</p>`)],
  ["allow", "html script when prefix closer does not end it", write("page.html", `<script>x</scriptx> a${DASH}b</script>`)],
  ["allow", "html script when it is unclosed", write("page.html", `<p>Hi</p>\n<script>\nconst w = a${DASH}b`)],
  ["allow", "html script when closer has space", write("page.html", `<script>x = a${DASH}b</script >`)],
  ["deny", "html text when it follows spaced closer", write("page.html", `<script>x = a${DASH}b</script >\n<p>the wall${DASH}it floats</p>`)],
  ["allow", "html script when path is uppercase", write("PAGE.HTML", `<script>x = a${DASH}b</script>`)],
  ["deny", "html visible text when path is uppercase", write("PAGE.HTML", `<p>the wall${DASH}it floats</p>`)],
  ["allow", "css calc when path is uppercase", write("STYLE.CSS", `.a { width: calc(100%${DASH}8px); }`)],
  ["deny", "html edit when bare script fragment reads as prose", edit("page.html", `const w = width${DASH}margin.right`)],
  ["allow", "html edit when it holds whole script block", edit("page.html", `<script>const w = a${DASH}b</script>`)],
  ["allow", "css file when calc subtracts", write("style.css", `.a { width: calc(100%${DASH}8px); }`)],
  ["deny", "css file when it holds em dash", write("style.css", `/* a ${EM} b */`)],
]

describe("em-dash guard", () => {
  for (const [want, label, event] of CASES) {
    it(`${want === "deny" ? "denies" : "allows"} ${label}`, () => {
      const got = checkEvent(event) ? "deny" : "allow"

      assert.equal(got, want, label)
    })
  }
})
