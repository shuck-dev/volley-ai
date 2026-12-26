import assert from "node:assert/strict"
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import plugin, {
  MINION_TIMEOUT_MS,
  hasPendingShell,
  pendingBackgroundOwned,
} from "../swarm-dispatch.js"
import { isPluginPrompt } from "../lib/plugin-prompt.js"

const roots = []

after(() => {
  for (const root of roots) rmSync(root, { recursive: true, force: true })
})

function makeFeed() {
  const queue = []
  let wake = null
  let closed = false

  function notify() {
    if (!wake) return
    const resolve = wake
    wake = null
    resolve()
  }

  return {
    push(event) {
      queue.push(event)
      notify()
    },
    close() {
      closed = true
      notify()
    },
    subscribe(options = {}) {
      const signal = options.signal

      return {
        async *[Symbol.asyncIterator]() {
          while (!closed && !signal?.aborted) {
            if (queue.length) {
              yield queue.shift()
              continue
            }
            await new Promise((resolve) => {
              wake = resolve
            })
          }
        },
      }
    },
  }
}

function settle() {
  return new Promise((resolve) => setTimeout(resolve, 25))
}

async function setupSwarm(options = {}) {
  const directory = mkdtempSync(join(tmpdir(), "swarm-dispatch-"))
  roots.push(directory)
  mkdirSync(join(directory, ".opencode", "agents"), { recursive: true })
  writeFileSync(join(directory, ".opencode", "agents", "tester.md"), "# tester\n")

  const tools = new Map()
  const feed = makeFeed()
  const hooks = new Map()
  const childIDs = []
  const childPrompts = []
  const reports = []
  const removals = []
  const interrupts = []
  let nextChild = 0
  let disposedHooks = 0
  let messages = options.messages ?? []
  delete process.env.GIT_DIR
  delete process.env.GIT_INDEX_FILE
  delete process.env.GIT_WORK_TREE
  delete process.env.GIT_PREFIX

  const session = {
    list: async () => ({ data: [] }),
    get: async () => ({}),
    create: async () => {
      nextChild++
      const id = `child-${nextChild}`
      childIDs.push(id)
      return { id }
    },
    prompt: async (input) => {
      if (input.sessionID === "dispatcher-1") reports.push(input)
      else childPrompts.push(input)
    },
    context: async () => messages,
    remove: async (input) => {
      removals.push(input.sessionID)
    },
    interrupt: async (input) => {
      interrupts.push(input.sessionID)
    },
  }

  if (options.hook !== false) {
    session.hook = async (name, callback) => {
      hooks.set(name, callback)
      return {
        dispose: async () => {
          disposedHooks++
        },
      }
    }
  }

  const context = {
    location: { directory },
    tool: {
      transform: async (callback) => {
        callback({
          add: (definition) => {
            tools.set(definition.name, definition)
          },
        })
      },
    },
    session,
    event: { subscribe: (subscribeOptions) => feed.subscribe(subscribeOptions) },
  }

  const dispose = await plugin.setup(context)
  const toolContext = { sessionID: "dispatcher-1" }

  return {
    feed,
    hooks,
    childIDs,
    childPrompts,
    reports,
    removals,
    interrupts,
    setMessages(value) {
      messages = value
    },
    async dispatch(label = "T1") {
      return tools.get("swarm_dispatch").execute(
        { minions: [{ agent: "tester", task: "do the work", label }] },
        toolContext,
      )
    },
    async status() {
      return tools.get("swarm_status").execute({}, toolContext)
    },
    async cleanup() {
      await dispose()
      feed.close()
    },
    get disposedHooks() {
      return disposedHooks
    },
  }
}

describe("swarm dispatch", () => {
  it("counts background work when idle session owns it", () => {
    const background = [
      { kind: "shell", sessionID: "child-1", shellID: "sh-1", command: "make capture" },
    ]

    assert.equal(pendingBackgroundOwned(background, "child-1"), true)
  })

  it("ignores background work when descendant owns it", () => {
    const background = [
      { kind: "shell", sessionID: "grandchild-1", shellID: "sh-1", command: "make capture" },
    ]

    assert.equal(pendingBackgroundOwned(background, "child-1"), false)
  })

  it("counts background subagent when session owns it", () => {
    const background = [
      { kind: "subagent", sessionID: "child-1", childSessionID: "grandchild-1", agent: "tester", description: "work" },
    ]

    assert.equal(pendingBackgroundOwned(background, "child-1"), true)
  })

  it("finds nothing pending when background list is empty or missing", () => {
    assert.equal(pendingBackgroundOwned([], "child-1"), false)
    assert.equal(pendingBackgroundOwned(undefined, "child-1"), false)
  })

  it("detects shell message when it is running", () => {
    const messages = [
      { type: "assistant", content: [{ type: "text", text: "Waiting..." }], finish: "stop" },
      { type: "shell", shellID: "sh-1", command: "make capture", status: "running" },
    ]

    assert.equal(hasPendingShell(messages), true)
  })

  it("ignores shell message when it has exited", () => {
    const messages = [
      { type: "shell", shellID: "sh-1", command: "make capture", status: "exited" },
      { type: "assistant", content: [{ type: "text", text: "Done" }], finish: "stop" },
    ]

    assert.equal(hasPendingShell(messages), false)
  })

  it("detects tool part when it is running or pending", () => {
    const running = [
      { type: "assistant", content: [{ type: "tool", state: { status: "running" } }] },
    ]
    const pending = [
      { type: "assistant", content: [{ type: "tool", state: { status: "pending" } }] },
    ]
    const completed = [
      { type: "assistant", content: [{ type: "tool", state: { status: "completed" } }] },
    ]

    assert.equal(hasPendingShell(running), true)
    assert.equal(hasPendingShell(pending), true)
    assert.equal(hasPendingShell(completed), false)
    assert.equal(hasPendingShell([]), false)
  })

  it("keeps minion timeout at 30 minutes", () => {
    assert.equal(MINION_TIMEOUT_MS, 30 * 60 * 1000)
  })
})

describe("swarm dispatch", () => {
  it("keeps minion alive when idle hook reports own background shell", async () => {
    const swarm = await setupSwarm({
      messages: [
        { type: "assistant", content: [{ type: "text", text: "Waiting on capture..." }], finish: "stop" },
      ],
    })

    try {
      await swarm.dispatch()
      assert.equal(swarm.childPrompts.length, 1)

      const idleHook = swarm.hooks.get("experimental.idle")
      assert.ok(idleHook, "plugin should register the experimental.idle hook")

      idleHook({
        sessionID: "child-1",
        background: [{ kind: "shell", sessionID: "child-1", shellID: "sh-1", command: "make capture" }],
      })
      swarm.feed.push({ type: "session.idle", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 0, "an intermediate waiting turn must not be reported")
      assert.equal(swarm.removals.length, 0, "the child session must stay alive while waiting")
      swarm.feed.push({ type: "session.execution.succeeded", data: { sessionID: "child-1" } })
      await settle()
      assert.equal(swarm.reports.length, 0, "a successful execution with background work still waits")
      assert.match((await swarm.status()).content, /waiting on background work/)

      swarm.setMessages([
        { type: "assistant", content: [{ type: "text", text: "Capture finished: all green" }], finish: "stop" },
      ])
      idleHook({ sessionID: "child-1", background: [] })
      swarm.feed.push({ type: "session.idle", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 1)
      assert.equal(swarm.reports[0].sessionID, "dispatcher-1")
      assert.match(swarm.reports[0].text, /Capture finished: all green/)
      assert.ok(isPluginPrompt(swarm.reports[0]), "the report is marked as sent by a plugin")
      assert.deepEqual(swarm.removals, ["child-1"])
    } finally {
      await swarm.cleanup()
    }
  })

  it("keeps minion open when unrelated event carries final assistant message", async () => {
    const swarm = await setupSwarm({
      messages: [
        { type: "assistant", content: [{ type: "text", text: "Waiting..." }], finish: "stop" },
      ],
    })

    try {
      await swarm.dispatch()
      swarm.feed.push({ type: "session.status", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 0)
      assert.equal(swarm.removals.length, 0)

      swarm.feed.push({ type: "session.idle", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 1)
      assert.match(swarm.reports[0].text, /Waiting\.\.\./)
    } finally {
      await swarm.cleanup()
    }
  })

  it("waits on running shell message when idle hook is unavailable", async () => {
    const swarm = await setupSwarm({
      hook: false,
      messages: [
        { type: "shell", shellID: "sh-1", command: "make capture", status: "running" },
        { type: "assistant", content: [{ type: "text", text: "Waiting..." }], finish: "stop" },
      ],
    })

    try {
      await swarm.dispatch()
      swarm.feed.push({ type: "session.idle", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 0)
      assert.equal(swarm.removals.length, 0)
      assert.match((await swarm.status()).content, /running/)

      swarm.setMessages([
        { type: "shell", shellID: "sh-1", command: "make capture", status: "exited" },
        { type: "assistant", content: [{ type: "text", text: "Capture finished" }], finish: "stop" },
      ])
      swarm.feed.push({ type: "session.idle", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 1)
      assert.match(swarm.reports[0].text, /Capture finished/)
      assert.deepEqual(swarm.removals, ["child-1"])
    } finally {
      await swarm.cleanup()
    }
  })

  it("reports failed execution at once when shell is still running", async () => {
    const swarm = await setupSwarm({
      messages: [
        { type: "shell", shellID: "sh-1", command: "make capture", status: "running" },
        { type: "assistant", content: [{ type: "text", text: "Waiting..." }], finish: "stop" },
      ],
    })

    try {
      await swarm.dispatch()
      swarm.feed.push({ type: "session.execution.failed", data: { sessionID: "child-1" } })
      await settle()

      assert.equal(swarm.reports.length, 1)
      assert.deepEqual(swarm.removals, ["child-1"])
    } finally {
      await swarm.cleanup()
    }
    assert.equal(swarm.disposedHooks, 1, "cleanup should dispose the idle hook registration")
  })
})
