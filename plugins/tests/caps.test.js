import assert from "node:assert/strict"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after as removeWhenDone, describe, it } from "node:test"

import plugin, { fullBodies, savedIssueBody } from "../caps.js"

const long = "x".repeat(630)

describe("caps plugin", () => {
  it("reads issue description when content is JSON text", () => {
    const content = JSON.stringify({ id: "SH-1", description: long, project: { description: "p" } })
    assert.equal(savedIssueBody({ content })?.length, 630)
  })

  it("reads description when result object holds it", () => {
    assert.equal(savedIssueBody({ description: "body" }), "body")
  })

  it("finds no description when content is plain text", () => {
    assert.equal(savedIssueBody({ content: "saved" }), null)
  })
})

describe("caps plugin", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  async function after(input, description) {
    const event = {
      tool: "linear_save_issue",
      status: "completed",
      input,
      result: { content: JSON.stringify({ id: "SH-1", description }) },
    }
    await handlers["execute.after"](event)

    return event.result.content
  }

  it("warns when patch leaves body over cap", async () => {
    assert.match(await after({ id: "SH-1", patch: "replace a line" }, long), /^\[caps: The saved issue body is now 630 chars/)
  })

  it("passes patch when body is under cap", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", patch: "replace a line" }, "short"), /\[caps:/)
  })

  it("passes save when only state changes", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", state: "Done" }, long), /\[caps:/)
  })

  it("denies save when description is over cap", async () => {
    assert.throws(() => handlers["execute.before"]({ tool: "linear_save_issue", input: { description: long } }), /the cap is 600/)
  })
})

describe("caps plugin", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  const before = (tool, input) => () => handlers["execute.before"]({ tool, input })
  const longComment = "c".repeat(330)

  for (const tool of ["linear_save_issue", "linear_CreateIssue", "linear_UpdateIssue"]) {
    it(`denies ${tool} when description is over cap`, () => {
      assert.throws(before(tool, { description: long }), /Issue body is 630 chars/)
    })

    it(`passes ${tool} when description is short`, () => {
      assert.doesNotThrow(before(tool, { description: "short" }))
    })
  }

  it("denies UpdateIssue when replace operation is over cap", () => {
    assert.throws(before("linear_UpdateIssue", { description: [{ type: "replace", value: long }] }), /Issue body is 630 chars/)
  })

  it("passes UpdateIssue before call when patch operation is over cap", () => {
    assert.doesNotThrow(before("linear_UpdateIssue", { description: [{ type: "patch", value: long }] }))
  })

  it("passes BulkUpdateIssue when description is over cap", () => {
    assert.doesNotThrow(before("linear_BulkUpdateIssue", { description: long }))
  })

  for (const tool of ["linear_BulkPostComment", "linear_BulkEditComment"]) {
    it(`ignores ${tool} when comment body is over cap`, () => {
      assert.doesNotThrow(before(tool, { body: longComment }))
    })
  }

  for (const tool of ["linear_createissue", "linear_updateissue", "linear_postcomment", "linear_editcomment"]) {
    it(`ignores near miss ${tool} when text is over cap`, () => {
      assert.doesNotThrow(before(tool, { description: long, body: longComment }))
    })
  }

  for (const tool of ["linear_save_comment", "linear_PostComment", "linear_EditComment"]) {
    it(`denies ${tool} when comment body is over cap`, () => {
      assert.throws(before(tool, { body: longComment }), /Comment body is 330 chars/)
    })

    it(`passes ${tool} when comment body is short`, () => {
      assert.doesNotThrow(before(tool, { body: "short" }))
    })
  }

  it("denies inline review comment when it is over cap", () => {
    const command = `gh api repos/o/r/pulls/1/reviews -X POST -d '{"body":"${"b".repeat(330)}"}'`
    assert.throws(before("bash", { command }), /An inline review comment is 330 chars/)
  })

  it("warns when UpdateIssue result carries long description", async () => {
    const event = {
      tool: "linear_UpdateIssue",
      status: "completed",
      input: { description: [{ type: "patch", value: "diff" }] },
      result: { content: JSON.stringify({ id: "SH-1", description: long }) },
    }
    await handlers["execute.after"](event)
    assert.match(event.result.content, /^\[caps: The saved issue body is now 630 chars/)
  })

  it("reads full bodies only from string and replace operations", () => {
    assert.deepEqual(fullBodies("a"), ["a"])
    assert.deepEqual(fullBodies([{ type: "replace", value: "b" }, { type: "patch", value: "c" }]), ["b"])
    assert.deepEqual(fullBodies(undefined), [])
  })
})

describe("caps plugin", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  const items = (marker, count) => Array.from({ length: count }, (_, index) => `${marker} kite ${index + 1} flies`).join("\n")
  const withCriteria = (count) => `## Acceptance criteria\n\n${items("-", count)}`
  const save = (description) => () => handlers["execute.before"]({ tool: "linear_UpdateIssue", input: { description } })
  const wayOut =
    "Merge criteria that describe one behaviour first; if the work is really two pieces, give each its own issue and criteria."
  const overMessage = `Issue body has 5 acceptance criteria; the limit is 4. ${wayOut}`
  const savedOverMessage = "saved issue body now has 5 acceptance criteria; the limit is 4."
  const both = `${withCriteria(5)}\n\n${"x".repeat(600)}`
  const holds = (part) => (error) => error.message.includes(part)
  const patch = { id: "SH-1", patch: "replace a line" }

  async function after(input, description) {
    const event = {
      tool: "linear_UpdateIssue",
      status: "completed",
      input,
      result: { content: JSON.stringify({ id: "SH-1", description }) },
    }
    await handlers["execute.after"](event)

    return event.result.content
  }

  it("passes save when criteria count is at limit", () => {
    assert.doesNotThrow(save(withCriteria(4)))
  })

  it("denies save when criteria count is over limit", () => {
    assert.throws(save(withCriteria(5)), holds(overMessage))
  })

  it("denies replace operation when criteria count is over limit", () => {
    assert.throws(save([{ type: "replace", value: withCriteria(5) }]), holds(overMessage))
  })

  it("counts criteria when bold title is underlined", () => {
    assert.throws(save(`<u>**Acceptance criteria**</u>\n\n${items("-", 5)}`), holds(overMessage))
  })

  it("counts criteria when title is plain line", () => {
    assert.throws(save(`Acceptance criteria:\n${items("-", 5)}`), holds(overMessage))
  })

  it("counts criteria when plain title is capitalised", () => {
    assert.throws(save(`Acceptance Criteria:\n${items("-", 5)}`), holds(overMessage))
  })

  it("counts criteria when plain labels group them", () => {
    assert.throws(save(`${withCriteria(3)}\n\nDog:\n${items("-", 2)}`), holds(overMessage))
  })

  it("counts criteria when items are numbered", () => {
    assert.throws(save(`## Acceptance criteria\n\n${items("1.", 3)}\n${items("2)", 2)}`), holds(overMessage))
  })

  it("counts criteria when lines end in CRLF", () => {
    assert.throws(save(withCriteria(5).replaceAll("\n", "\r\n")), holds(overMessage))
  })

  it("counts criteria when item holds bold text", () => {
    assert.throws(save(`## Acceptance criteria\n\n- [ ] **Knob** clicks\n${items("-", 4)}`), holds(overMessage))
  })

  it("passes save when long list is under later underlined title", () => {
    assert.doesNotThrow(save(`${withCriteria(2)}\n\n<u>**Notes**</u>\n\n${items("-", 5)}`))
  })

  it("counts star bullets when colon is inside bold title", () => {
    assert.throws(save(`**Acceptance criteria:**\n\n${items("*", 5)}`), holds(overMessage))
  })

  it("counts checkboxes when colon follows bold title", () => {
    assert.throws(save(`**Acceptance criteria**:\n${items("- [ ]", 3)}\n${items("* [x]", 2)}`), holds(overMessage))
  })

  it("passes save when extra items are nested", () => {
    assert.doesNotThrow(save(`${withCriteria(4)}\n${items("  -", 3)}`))
  })

  it("passes save when long list is under later heading", () => {
    assert.doesNotThrow(save(`${withCriteria(2)}\n\n## Notes\n\n${items("-", 5)}`))
  })

  it("passes save when long list is under later bold line", () => {
    assert.doesNotThrow(save(`${withCriteria(2)}\n\n**Notes**\n\n${items("-", 5)}`))
  })

  it("passes save when body has no criteria section", () => {
    assert.doesNotThrow(save(items("-", 5)))
  })

  it("passes save when only state changes on issue over criteria limit", async () => {
    assert.doesNotMatch(await after({ id: "SH-1", state: "Done" }, withCriteria(5)), /\[caps:/)
  })

  it("blocks patch when saved criteria count is over limit", async () => {
    assert.ok((await after(patch, `## Acceptance criteria\n\n${items("*", 5)}`)).includes(savedOverMessage))
  })

  it("passes patch when saved criteria count is at limit", async () => {
    assert.doesNotMatch(await after(patch, withCriteria(4)), /\[caps:/)
  })

  it("names length when body breaks both limits", () => {
    assert.throws(save(both), holds("the cap is 600"))
  })

  it("names criteria when body breaks both limits", () => {
    assert.throws(save(both), holds(overMessage))
  })

  it("names length when patched body breaks both limits", async () => {
    assert.ok((await after(patch, both)).includes("the cap is 600"))
  })

  it("names criteria when patched body breaks both limits", async () => {
    assert.ok((await after(patch, both)).includes(savedOverMessage))
  })
})

describe("caps plugin", async () => {
  const handlers = {}
  await plugin.setup({ tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  const directory = mkdtempSync(join(tmpdir(), "zz-caps-"))
  removeWhenDone(() => rmSync(directory, { recursive: true }))

  const run = (command) => () => handlers["execute.before"]({ tool: "bash", input: { command }, cwd: directory })
  const atCap = "p".repeat(800)
  const over = "p".repeat(801)
  const heredoc = `gh pr create --title t --body "$(cat <<'EOF'\n${over}\nEOF\n)"`
  const quotedCommit = `git commit -m "$(cat <<'EOF'\ndocs: how gh pr create --body ${over} reads\nEOF\n)"`

  writeFileSync(join(directory, "over.md"), over)
  writeFileSync(join(directory, "bump.md"), `Fixed lint.\n\n---\n\n${over}\n`)

  const denied = [
    ["body flag", `gh pr create --body ${over}`],
    ["short body flag", `gh pr create -b ${over}`],
    ["body flag with equals sign", `gh pr edit 7 --body=${over}`],
    ["body file", "gh pr edit 7 --body-file over.md"],
    ["short body file flag", "gh pr create -F over.md"],
    ["heredoc substitution", heredoc],
  ]
  const passed = [
    ["body is at cap", `gh pr create --body ${atCap}`],
    ["only part below separator is long", "gh pr edit 7 -F bump.md"],
    ["only title changes", `gh pr edit 7 --title ${over}`],
    ["only label changes", `gh pr edit 7 --add-label ${over}`],
    ["commit message quotes gh pr create", quotedCommit],
    ["body file is missing", "gh pr create -F missing.md"],
  ]

  const approve = "gh workflow run bot-review.yml -f pr=7 -f event=APPROVE"
  const verdicts = [
    ["has line break", `${"s".repeat(450)}\n${"s".repeat(449)}`, 900],
    ["has apostrophe", `it's ${"s".repeat(895)}`, 900],
    ["is 1 char over cap", "s".repeat(301), 301],
  ]

  for (const [name, body, length] of verdicts) {
    it(`denies synthesis body when it ${name}`, () => {
      assert.throws(run(`${approve} -f body="${body}"`), new RegExp(`Synthesis verdict body is ${length} chars`))
    })
  }

  it("passes synthesis body when it is at cap", () => {
    assert.doesNotThrow(run(`${approve} -f body="${"s".repeat(300)}"`))
  })

  for (const [name, command] of denied) {
    it(`denies PR body over cap when command uses ${name}`, () => {
      assert.throws(run(command), /PR body is 801 chars; the cap is 800/)
    })
  }

  for (const [name, command] of passed) {
    it(`passes PR command when ${name}`, () => {
      assert.doesNotThrow(run(command))
    })
  }
})
