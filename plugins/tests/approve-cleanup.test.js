import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { execFileSync } from "node:child_process"
import { chmodSync, existsSync, mkdirSync, mkdtempSync, writeFileSync, appendFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"

import plugin, { approvedPrs } from "../approve-cleanup.js"

describe("approve-cleanup approvedPrs", () => {
  // The same commands are pinned in hooks/tests/approve-cleanup.test.sh.
  const dismiss = 'gh workflow run bot-review.yml -f pr=21 -f event=DISMISS -f body="Changing the icons."'
  const approve = 'gh workflow run bot-review.yml -f pr=22 -f event=APPROVE -f body="Reviewed at \\`3bcd\\`; all pass."'
  const commands = [
    ["an approve", "gh workflow run bot-review.yml -f pr=1550 -f event=APPROVE -f body='Clean.'", ["1550"]],
    ["flags in the other order", 'gh workflow run bot-review.yml -f event=APPROVE -f pr=7 -f body="Clean."', ["7"]],
    ["a request for changes", "gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body=x", []],
    ["a dismiss", "gh workflow run bot-review.yml -f pr=9 -f event=DISMISS", []],
    ["another workflow", "gh workflow run test.yml -f pr=9 -f event=APPROVE", []],
    ["a body quoting an approve", "gh workflow run bot-review.yml -f pr=9 -f event=REQUEST_CHANGES -f body='gh workflow run bot-review.yml -f event=APPROVE -f pr=1'", []],
    ["echoed words", 'echo "gh workflow run bot-review.yml -f pr=9 -f event=APPROVE"', []],
    ["a dismiss then an approve", `gh pr ready 21 --undo 2>&1 | grep x; ${dismiss}; ${approve} && gh pr ready 22 2>&1 | grep x`, ["22"]],
    ["an approve then a dismiss", `${approve} && ${dismiss}`, ["22"]],
    ["two approves", `gh workflow run bot-review.yml -f pr=21 -f event=APPROVE; ${approve}`, ["21", "22"]],
    ["an approve split over lines", "gh workflow run bot-review.yml \\\n  -f event=APPROVE \\\n  -f pr=22", ["22"]],
    ["an approve quoted in code", `python3 -c 'run("gh workflow run bot-review.yml -f pr=21 -f event=APPROVE")'`, []],
    ["an approve in a heredoc", "cat <<EOF\ngh workflow run bot-review.yml -f pr=21 -f event=APPROVE\nEOF", []],
  ]

  const run = "gh workflow run bot-review.yml -f pr=22 -f event=APPROVE"
  const conditional = [
    [`gh pr checks 22 || ${run}`, []],
    [`if gh pr checks 22 --required; then ${run}; fi`, []],
    [`if false; then echo no; ${run}; fi`, []],
    [`if true; then echo yes; else ${run}; fi`, []],
    [`if true; then if true; then echo in; fi; ${run}; fi`, []],
    [`if true; then echo yes; fi; ${run}`, ["22"]],
    [`gh pr ready 22 || true; ${run}`, ["22"]],
    [`if ${run}; then echo sent; fi`, ["22"]],
    [`${run} -R shuck-dev/other`, []],
    [`${run} --repo=other/volley`, []],
    [`${run} -Rshuck-dev/volley-ai`, []],
    [`${run} -R shuck-dev/volley`, ["22"]],
    [`${run} --repo=shuck-dev/volley`, ["22"]],
  ]

  for (const [command, numbers] of conditional) {
    it(`reads ${command}`, async () => assert.deepEqual(await approvedPrs(command), numbers))
  }

  for (const [name, command, numbers] of commands) {
    it(`reads ${name}`, async () => assert.deepEqual(await approvedPrs(command), numbers))
  }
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
