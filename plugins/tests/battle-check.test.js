import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { chmodSync, mkdirSync, mkdtempSync, writeFileSync } from "node:fs"
import { execFileSync } from "node:child_process"
import { tmpdir } from "node:os"
import { join } from "node:path"

// A commit hook leaves git variables set that would point the scratch repositories at this one.
for (const name of ["GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX"]) delete process.env[name]

const work = mkdtempSync(join(tmpdir(), "battle-check-"))
mkdirSync(join(work, "bin"))
writeFileSync(
  join(work, "bin", "gh"),
  `#!/usr/bin/env bash
case "$*" in
  *"--head other/branch "*"--state open"*) echo 1360 ;;
esac
`,
)
chmodSync(join(work, "bin", "gh"), 0o755)
mkdirSync(join(work, "repo"))
execFileSync("git", ["init", "-q", "-b", "feature/1-x", join(work, "repo")])
execFileSync("git", ["init", "-q", "-b", "main", join(work, "repo-on-main")])
process.env.PATH = `${join(work, "bin")}:${process.env.PATH}`

const { default: plugin, namesBranch } = await import("../battle-check.js")
const { isPluginPrompt } = await import("../lib/plugin-prompt.js")

// Runs one session, then returns the prompts sent when it went idle.
async function idlePrompts(steps, repository = "repo") {
  const handlers = {}
  const prompts = []
  let idle
  const idleSeen = new Promise((resolve) => (idle = resolve))
  const context = {
    directory: join(work, repository),
    tool: { hook: async (name, fn) => { handlers[name] = fn } },
    session: { prompt: async (prompt) => { prompts.push(prompt) } },
    event: {
      subscribe: () => ({
        async *[Symbol.asyncIterator]() {
          await idleSeen
          yield { data: { sessionID: "s" } }
        },
      }),
    },
  }
  const dispose = await plugin.setup(context)

  for (const [kind, arg, out] of steps) {
    if (kind === "agent") {
      await handlers["execute.before"]({ sessionID: "s", tool: "task", input: { subagent_type: "code-quality", description: arg } })
    } else {
      await handlers["execute.after"]({
        sessionID: "s",
        tool: "bash",
        status: "completed",
        input: { command: `git push && gh pr create --draft --title "x"${arg}` },
        result: { content: out },
      })
    }
  }

  idle()
  await new Promise((resolve) => setTimeout(resolve, 20))
  dispose()

  return prompts
}

async function blocked(steps, repository) {
  return (await idlePrompts(steps, repository)).length > 0
}

const piped = [" --head other/branch | tail -1", "draft\n"]
const url = (number) => ["", `https://github.com/shuck-dev/volley/pull/${number}\n`]

describe("battle-check namesBranch", () => {
  it("matches the whole token", () => assert.ok(namesBranch("Review (other/branch).", "other/branch")))
  it("rejects a longer branch", () => assert.ok(!namesBranch("Review other/branch-two", "other/branch")))
  it("rejects a prefix of the branch", () => assert.ok(!namesBranch("Review other/bran", "other/branch")))
  it("rejects a different owner", () => assert.ok(!namesBranch("Review another/branch", "other/branch")))
  it("treats regex characters literally", () => assert.ok(!namesBranch("Review otherXbranch", "other.branch")))

  // The same briefs are pinned in hooks/tests/battle-check.test.sh.
  const briefs = [
    [true, "Review `origin/other/branch` in the tree"],
    [true, "Review refs/heads/other/branch"],
    [true, "Review refs/remotes/origin/other/branch"],
    [true, "Run git diff origin/main...origin/other/branch first"],
    [false, "Run git log other/branch..main"],
    [false, "Run git diff origin/other/branch...origin/child/branch"],
    [false, "Review origin/other/branch-two"],
    [false, "Review origin/other/bran"],
    [false, "Review upstream-fork/other/branch"],
    [false, "Review myorigin/other/branch"],
    [false, "Review origin/other/branch.v2"],
    [false, "Review other/branch.v2"],
    [false, "Review origin/other/branch/part"],
  ]

  for (const [named, brief] of briefs) {
    it(`${named ? "counts" : "ignores"}: ${brief}`, () => assert.equal(namesBranch(brief, "other/branch"), named))
  }
})

describe("battle-check branch matching", () => {
  it("allows a reviewer before the create naming the --head branch", async () => {
    assert.equal(await blocked([["agent", "Review branch other/branch"], ["create", ...piped]]), false)
  })

  it("allows a reviewer after the create naming the --head branch", async () => {
    assert.equal(await blocked([["create", ...piped], ["agent", "Review (other/branch)."]]), false)
  })

  it("blocks a reviewer naming a different branch", async () => {
    assert.equal(await blocked([["agent", "Review branch another/branch"], ["create", ...piped]]), true)
  })

  it("blocks a reviewer naming only a branch-name prefix", async () => {
    assert.equal(await blocked([["agent", "Review branch other/bran"], ["create", ...piped]]), true)
  })

  it("blocks a reviewer naming a longer branch", async () => {
    assert.equal(await blocked([["agent", "Review branch other/branch-two"], ["create", ...piped]]), true)
  })

  it("allows a reviewer naming the session branch when there is no --head", async () => {
    assert.equal(await blocked([["agent", "Review feature/1-x"], ["create", ...url(21)]]), false)
  })

  it("blocks a reviewer naming a longer session branch when there is no --head", async () => {
    assert.equal(await blocked([["agent", "Review feature/1-xy"], ["create", ...url(21)]]), true)
  })

  it("blocks a PR opened from a session on main, whose range a brief names", async () => {
    assert.equal(await blocked([["create", ...url(21)], ["agent", "Run git diff origin/main...HEAD"]], "repo-on-main"), true)
  })

  it("still counts the number for a PR opened from a session on main", async () => {
    assert.equal(await blocked([["create", ...url(21)], ["agent", "Review PR 21 against origin/main"]], "repo-on-main"), false)
  })

  it("blocks a PR with no reviewer at all", async () => {
    assert.equal(await blocked([["create", ...piped]]), true)
  })

  it("marks its prompt as one a plugin sent", async () => {
    const prompts = await idlePrompts([["create", ...piped]])
    assert.deepEqual(prompts.map(isPluginPrompt), [true])
  })

  it("still allows a reviewer naming the PR number after the create", async () => {
    assert.equal(await blocked([["create", ...url(21)], ["agent", "Review PR 21"]]), false)
  })
})
