import assert from "node:assert/strict"
import { describe, it } from "node:test"

const CREATE = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|$)/
const PR_URL = /github\.com\/[^/\s"]+\/[^/\s"]+\/pull\/(\d+)/g

describe("battle-reminder CREATE", () => {
  const fires = (label, cmd) => it(label, () => assert.ok(CREATE.test(cmd)))
  const quiet = (label, cmd) => it(label, () => assert.ok(!CREATE.test(cmd)))

  fires("plain create", 'gh pr create --draft --title "feat: x"')
  fires("test: title", 'gh pr create --draft --title "test: x"')
  fires("piped to tail", 'gh pr create --draft --title "feat: x" | tail -1')
  fires("after a push", "git push -u origin HEAD && gh pr create --draft")
  fires("after an env assignment", "GH_TOKEN=x gh pr create --draft")

  quiet("echoing the words", 'echo "gh pr create"')
  quiet("grep for the words", 'grep -rn "gh pr create" docs')
  quiet("another gh command", "gh pr view 5")
})

describe("battle-reminder PR_URL", () => {
  it("reads the number from a pull URL", () => {
    const urls = [..."https://github.com/shuck-dev/volley/pull/1348\n".matchAll(PR_URL)]
    assert.equal(urls[0][1], "1348")
  })

  it("finds nothing in a piped output", () => {
    assert.equal([..."draft\n".matchAll(PR_URL)].length, 0)
  })
})

describe("battle-reminder PR resolution without a URL", async () => {
  const { mkdtempSync, mkdirSync, writeFileSync, chmodSync } = await import("node:fs")
  const { execFileSync } = await import("node:child_process")
  const { tmpdir } = await import("node:os")
  const { join } = await import("node:path")

  const work = mkdtempSync(join(tmpdir(), "battle-reminder-"))
  mkdirSync(join(work, "bin"))
  writeFileSync(
    join(work, "bin", "gh"),
    `#!/usr/bin/env bash
case "$*" in
  *"--head feature/1-x "*"--state open"*) echo 1350 ;;
  *"--head other/branch "*"--state open"*) echo 1360 ;;
esac
`,
  )
  chmodSync(join(work, "bin", "gh"), 0o755)
  for (const [dir, branch] of [["open", "feature/1-x"], ["merged", "merged/branch"]]) {
    mkdirSync(join(work, dir))
    execFileSync("git", ["init", "-q", "-b", branch, join(work, dir)])
  }
  process.env.PATH = `${join(work, "bin")}:${process.env.PATH}`

  const { default: plugin } = await import("../battle-reminder.js")

  async function remind(directory, command) {
    let handler
    await plugin.setup({ directory, tool: { hook: async (_name, fn) => { handler = fn } } })
    const event = { tool: "bash", status: "completed", input: { command }, result: { content: "draft\n" } }
    await handler(event)
    return event.result.content
  }

  it("names the open PR for --head", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create --draft --head feature/1-x"), /PR #1350/)
  })

  it("does not guess the session branch without --head", async () => {
    assert.match(await remind(join(work, "open"), "gh pr create --draft | tail -1"), /the PR just opened/)
  })

  it("does not guess after a cd into a worktree", async () => {
    assert.match(await remind(join(work, "open"), "cd /tmp/wt && gh pr create --draft"), /the PR just opened/)
  })

  it("honours -R with --head", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create -R shuck-dev/volley --head feature/1-x"), /PR #1350/)
  })

  it("honours --head over the current branch", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create --draft --head other/branch"), /PR #1360/)
  })

  it("strips an owner prefix from -H", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create -H me:other/branch"), /PR #1360/)
  })

  it("gives an off-stream PR one reviewer", async () => {
    const text = await remind(join(work, "merged"), "gh pr create --draft --head feature/1-x")
    assert.match(text, /off-stream PR \(a sweep, chore, docs, config or small fix\) gets one reviewer/)
    assert.doesNotMatch(text, /Josh to review/)
  })
})
