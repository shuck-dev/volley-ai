import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { execFileSync } from "node:child_process"
import { chmodSync, existsSync, mkdirSync, mkdtempSync, writeFileSync, appendFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"

import plugin, { approvedPr } from "../approve-cleanup.js"

describe("approve-cleanup approvedPr", () => {
  it("reads the number from an approve", () => {
    assert.equal(approvedPr("gh workflow run bot-review.yml -f pr=1550 -f event=APPROVE -f body='Clean.'"), "1550")
  })

  it("reads the number when the flags come in the other order", () => {
    assert.equal(approvedPr('gh workflow run bot-review.yml -f event=APPROVE -f pr=7 -f body="Clean."'), "7")
  })

  it("ignores a request for changes", () => {
    assert.equal(approvedPr("gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body=x"), null)
  })

  it("ignores a dismiss", () => {
    assert.equal(approvedPr("gh workflow run bot-review.yml -f pr=9 -f event=DISMISS"), null)
  })

  it("ignores another workflow", () => {
    assert.equal(approvedPr("gh workflow run test.yml -f pr=9 -f event=APPROVE"), null)
  })

  it("ignores a body that quotes an approve", () => {
    const command = "gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body='gh workflow run bot-review.yml -f event=APPROVE -f pr=1'"
    assert.equal(approvedPr(command), null)
  })

  it("ignores echoing the words", () => {
    assert.equal(approvedPr('echo "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"'), null)
  })
})

describe("approve-cleanup after an approve", async () => {
  // A commit hook leaves git variables set that would point the scratch repositories at this one.
  for (const name of ["GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX"]) delete process.env[name]

  const work = mkdtempSync(join(tmpdir(), "approve-cleanup-"))
  const main = join(work, "main")
  const git = (...args) => execFileSync("git", args, { encoding: "utf8" })

  mkdirSync(join(work, "bin"))
  writeFileSync(join(work, "bin", "gh"), '#!/usr/bin/env bash\necho "$FAKE_HEAD_BRANCH"\n')
  chmodSync(join(work, "bin", "gh"), 0o755)
  git("init", "-q", "-b", "main", main)
  git("-C", main, "config", "user.email", "test@example.com")
  git("-C", main, "config", "user.name", "test")
  writeFileSync(join(main, "icon.png.import"), "texture\n")
  writeFileSync(join(main, "file.txt"), "code\n")
  git("-C", main, "add", ".")
  git("-C", main, "commit", "-q", "-m", "seed")
  process.env.PATH = `${join(work, "bin")}:${process.env.PATH}`
  process.env.WATCH_MAIN_TREE = main

  function addWorktree(branch) {
    const path = join(work, "trees", branch)
    git("-C", main, "worktree", "add", "-q", "-b", branch, path, "main")
    git("-C", path, "commit", "-q", "--allow-empty", "-m", `work on ${branch}`)
    git("-C", main, "branch", `worktree-agent-${branch.replace("feat/", "")}`, branch)

    return path
  }

  async function approve(branch, command = "gh workflow run bot-review.yml -f pr=5 -f event=APPROVE -f body='Clean.'") {
    process.env.FAKE_HEAD_BRANCH = branch
    let handler
    await plugin.setup({ tool: { hook: async (_name, fn) => { handler = fn } } })
    const event = { tool: "bash", status: "completed", input: { command }, result: { content: "ok\n" } }
    await handler(event)

    return event.result.content
  }

  const branchExists = (name) => git("-C", main, "branch", "--list", name).trim() !== ""

  it("removes a clean worktree and the harness branch", async () => {
    const path = addWorktree("feat/clean")
    assert.match(await approve("feat/clean"), /worktree: removed/)
    assert.equal(existsSync(path), false)
    assert.equal(branchExists("worktree-agent-clean"), false)
  })

  it("restores .import churn then removes", async () => {
    const path = addWorktree("feat/import")
    appendFileSync(join(path, "icon.png.import"), "changed\n")
    assert.match(await approve("feat/import"), /worktree: removed/)
    assert.equal(existsSync(path), false)
  })

  it("leaves a worktree with a real change", async () => {
    const path = addWorktree("feat/dirty")
    appendFileSync(join(path, "file.txt"), "changed\n")
    assert.match(await approve("feat/dirty"), /is dirty, left alone/)
    assert.equal(existsSync(path), true)
    assert.equal(branchExists("worktree-agent-dirty"), true)
  })

  it("says so when there is no worktree", async () => {
    git("-C", main, "branch", "feat/none")
    assert.match(await approve("feat/none"), /worktree: none for 'feat\/none'/)
  })

  it("leaves a branch checked out in the main tree", async () => {
    git("-C", main, "switch", "-q", "-c", "feat/maintree")
    assert.match(await approve("feat/maintree"), /checked out in the main tree, left alone/)
    assert.equal(git("-C", main, "branch", "--show-current").trim(), "feat/maintree")
    git("-C", main, "switch", "-q", "main")
  })

  it("does nothing for a request for changes", async () => {
    const content = await approve("feat/dirty", "gh workflow run bot-review.yml -f pr=5 -f event=REQUEST_CHANGES -f body=x")
    assert.equal(content, "ok\n")
  })

  it("does nothing when the call did not complete", async () => {
    let handler
    await plugin.setup({ tool: { hook: async (_name, fn) => { handler = fn } } })
    const event = { tool: "bash", status: "error", input: { command: "gh workflow run bot-review.yml -f pr=5 -f event=APPROVE" }, result: { content: "boom\n" } }
    await handler(event)
    assert.equal(event.result.content, "boom\n")
  })
})
