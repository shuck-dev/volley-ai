import assert from "node:assert/strict"
import { describe, it } from "node:test"

import { isPluginPrompt } from "../lib/plugin-prompt.js"
import plugin, { GH_READ, MENTIONS_PR, STATE_CLAIM } from "../pr-state-check.js"

// ---- MENTIONS_PR ----

describe("PR mention pattern", () => {
  const should = (label, text) => it(`matches ${label}`, () => assert.ok(MENTIONS_PR.test(text)))
  const shouldNotMatch = (label, text) => it(`ignores ${label}`, () => assert.ok(!MENTIONS_PR.test(text)))

  should("PR #1001", "PR #1001 is merged")
  should("pull request #1001", "pull request #1001 needs review")
  should("bare #number when no issue word precedes it", "#1001 passed all checks")
  should("word PRs when it stands alone", "both PRs are green")
  should("words pull request when they stand alone", "the pull request is ready")

  shouldNotMatch("GitHub issue number", "GitHub issue #1011 is open")
  shouldNotMatch("bare issue number", "issue #1011 tracks the LFS work")
  shouldNotMatch("ticket number", "ticket #1011 has no comments")
  shouldNotMatch("SH- reference", "SH-522 is Ready")
  shouldNotMatch("text when it mentions no PR", "the game runs at 120 fps")
})

// ---- STATE_CLAIM ----

describe("state claim pattern", () => {
  const matches = (label, text) => it(`matches ${label}`, () => assert.ok(STATE_CLAIM.test(text)))
  const noMatch = (label, text) => it(`ignores ${label}`, () => assert.ok(!STATE_CLAIM.test(text)))

  matches("merged", "PR #1002 merged")
  matches("is open", "PR #1001 is open")
  matches("is closed", "the PR is closed")
  matches("approved", "review approved by Zaphod")
  matches("passing", "CI is all passing")
  matches("failing", "checks are failing on main")
  matches("mergeable", "PR is mergeable")
  matches("green", "all checks green")
  matches("red", "CI is red")
  matches("ready to merge", "ready to merge after rebase")
  matches("review passed", "review passed with 2 approvals")
  matches("auto-merge", "auto-merge is enabled")
  matches("automerge", "automerge after CI")

  noMatch("open inside word opencode", "opencode is running")
  noMatch("approved inside word disapproved", "the change was disapproved")
  noMatch("merge inside word emerge", "they emerge from the void")
})

// ---- GH_READ ----

describe("gh read pattern", () => {
  const isRead = (label, command) => it(`matches ${label}`, () => assert.ok(GH_READ.test(command)))
  const notRead = (label, command) => it(`ignores ${label}`, () => assert.ok(!GH_READ.test(command)))

  isRead("gh pr view", "gh pr view 1001 --json state,mergeable")
  isRead("gh pr list", "gh pr list --state open --json number,state")
  isRead("gh pr status", "gh pr status")
  isRead("gh pr checks", "gh pr checks 1001")
  isRead("gh api pulls", "gh api repos/shuck-dev/volley/pulls/1001")

  notRead("gh issue view", "gh issue view 1011 --json title")
  notRead("git log", "git log --oneline -5")
})

// ---- combined: MENTIONS_PR && STATE_CLAIM ----

describe("PR state check patterns", () => {
  const fires = (label, text) => it(`fire on ${label}`, () => {
    assert.ok(MENTIONS_PR.test(text), "MENTIONS_PR should match")
    assert.ok(STATE_CLAIM.test(text), "STATE_CLAIM should match")
  })
  const silent = (label, text) => it(`stay quiet on ${label}`, () => {
    const match = MENTIONS_PR.test(text) && STATE_CLAIM.test(text)
    assert.ok(!match, "should not fire")
  })

  fires("PR #N merged", "PR #1002 merged yesterday")
  fires("bare #N is open", "#1001 is open and mergeable")
  fires("PRs green", "both PRs are green after the push")
  fires("pull request review passed", "the pull request review passed")
  fires("bare #N ready to merge", "#1001 ready to merge")

  silent("GitHub issue #N is open", "GitHub issue #1011 is open, no comments")
  silent("bare issue #N is open", "issue #1011 is open")
  silent("state word when text mentions no PR", "the game runs at 120 fps and is green")
  silent("SH- reference with state", "SH-522 is open and ready")
})

// Runs a session whose every turn claims a PR state, and returns the prompts sent.
async function idlePrompts(turns) {
  const handlers = {}
  const prompts = []
  const claim = { type: "assistant", content: [{ type: "text", text: "PR #1002 merged" }] }
  const dispose = await plugin.setup({
    tool: { hook: async (name, handler) => { handlers[name] = handler } },
    session: {
      context: async () => [claim],
      prompt: async (prompt) => { prompts.push(prompt) },
    },
    event: {
      subscribe: () => ({
        async *[Symbol.asyncIterator]() {
          for (const command of turns) {
            handlers["execute.before"]({ sessionID: "s", tool: "bash", input: { command } })
            yield { data: { sessionID: "s" } }
          }
        },
      }),
    },
  })

  await new Promise((resolve) => setTimeout(resolve, 20))
  dispose()

  return prompts
}

describe("PR state check", () => {
  it("marks prompt as sent by plugin when turn claims PR state", async () => {
    const prompts = await idlePrompts(["git status"])
    assert.deepEqual(prompts.map(isPluginPrompt), [true])
  })

  it("stays quiet when turn read PR", async () => {
    assert.equal((await idlePrompts(["gh pr view 1002"])).length, 0)
  })

  it("prompts when later turn claims state without reading PR", async () => {
    assert.equal((await idlePrompts(["gh pr view 1002", "git status"])).length, 1)
  })
})
