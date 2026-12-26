import assert from "node:assert/strict"
import { describe, it } from "node:test"

const CREATE = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|$)/
const PR_URL = /github\.com\/[^/\s"]+\/[^/\s"]+\/pull\/(\d+)/g

describe("battle reminder", () => {
  const fires = (label, command) => it(`matches ${label}`, () => assert.ok(CREATE.test(command)))
  const quiet = (label, command) => it(`ignores ${label}`, () => assert.ok(!CREATE.test(command)))

  fires("plain pr create", 'gh pr create --draft --title "feat: x"')
  fires("create when title starts with test:", 'gh pr create --draft --title "test: x"')
  fires("create when it is piped to tail", 'gh pr create --draft --title "feat: x" | tail -1')
  fires("create when it follows push", "git push -u origin HEAD && gh pr create --draft")
  fires("create when environment assignment comes first", "GH_TOKEN=x gh pr create --draft")

  quiet("echo of gh pr create", 'echo "gh pr create"')
  quiet("grep for gh pr create", 'grep -rn "gh pr create" docs')
  quiet("gh command when it is not create", "gh pr view 5")
})

describe("battle reminder", () => {
  it("reads number from pull URL", () => {
    const urls = [..."https://github.com/shuck-dev/volley/pull/1348\n".matchAll(PR_URL)]
    assert.equal(urls[0][1], "1348")
  })

  it("finds no number when output holds no URL", () => {
    assert.equal([..."draft\n".matchAll(PR_URL)].length, 0)
  })
})

describe("battle reminder", async () => {
  const { mkdtempSync, mkdirSync, writeFileSync, chmodSync } = await import("node:fs")
  const { execFileSync } = await import("node:child_process")
  const { tmpdir } = await import("node:os")
  const { join } = await import("node:path")

  // A commit hook leaves git variables set that would point the scratch repositories at this one.
  for (const name of ["GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX"]) delete process.env[name]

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

  async function remind(directory, command, content = "draft\n", status = "completed") {
    let handler
    await plugin.setup({ directory, tool: { hook: async (_name, fn) => { handler = fn } } })
    const event = { tool: "bash", status, input: { command }, result: { content } }
    await handler(event)

    return event.result.content
  }

  it("names PR #1350 when --head has open PR", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create --draft --head feature/1-x"), /PR #1350/)
  })

  it("gives no PR number when piped create has no --head", async () => {
    assert.match(await remind(join(work, "open"), "gh pr create --draft | tail -1"), /the PR just opened/)
  })

  it("gives no PR number when create follows cd into worktree", async () => {
    assert.match(await remind(join(work, "open"), "cd /tmp/wt && gh pr create --draft"), /the PR just opened/)
  })

  it("names PR #1350 when create takes -R and --head", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create -R shuck-dev/volley --head feature/1-x"), /PR #1350/)
  })

  it("names PR #1360 when --head differs from current branch", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create --draft --head other/branch"), /PR #1360/)
  })

  it("names PR #1360 when -H has owner prefix", async () => {
    assert.match(await remind(join(work, "merged"), "gh pr create -H me:other/branch"), /PR #1360/)
  })

  const url = "https://github.com/shuck-dev/volley/pull/1348\n"

  it("stays quiet when heredoc body holds gh pr create", async () => {
    const command = "cat > /tmp/t.sh <<'EOF'\ngh pr create --draft\nEOF\nbash /tmp/t.sh"
    assert.doesNotMatch(await remind(join(work, "open"), command, url), /battle-reminder/)
  })

  it("stays quiet when indented heredoc body holds gh pr create", async () => {
    assert.doesNotMatch(await remind(join(work, "open"), "cat <<-EOF\n\tgh pr create\n\tEOF", url), /battle-reminder/)
  })

  it("stays quiet when multiline quoted string holds gh pr create", async () => {
    assert.doesNotMatch(await remind(join(work, "open"), 'printf "%s" "note\ngh pr create --draft"', url), /battle-reminder/)
  })

  it("names PR #1348 when create follows heredoc", async () => {
    assert.match(await remind(join(work, "open"), "cat <<EOF\nhi\nEOF\ngh pr create --draft", url), /PR #1348/)
  })

  it("names PR #1348 when body quotes gh pr create", async () => {
    assert.match(await remind(join(work, "open"), 'gh pr create --draft --body "see gh pr create"', url), /PR #1348/)
  })

  it("stays quiet when create fails", async () => {
    assert.doesNotMatch(await remind(join(work, "open"), "gh pr create --draft", "GraphQL: error", "error"), /battle-reminder/)
  })

  it("gives one reviewer to off-stream PR when create succeeds", async () => {
    const text = await remind(join(work, "merged"), "gh pr create --draft --head feature/1-x")
    assert.match(text, /off-stream PR \(a sweep, chore, docs, config or small fix\) gets one reviewer/)
    assert.doesNotMatch(text, /Josh to review/)
  })
})
