// Swarm dispatch for OpenCode: parallel, non-blocking subagents that report back
// to the dispatcher when done. Fills the gap left by the native task tool (which
// is sequential and blocking). Design: SWARM-DISPATCH-SCOPE.md.

import { Plugin } from "@opencode/plugin"
import { readFileSync, writeFileSync, mkdirSync, symlinkSync, existsSync } from "node:fs"
import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { fileURLToPath } from "node:url"
import { dirname, join } from "node:path"
import os from "node:os"

const execFileAsync = promisify(execFile)

// Pool is canonical data in codenames.json (authority: feedback_sub_agent_codenames),
// not hardcoded here, so it can't drift.
const NAME_POOLS = (() => {
  try {
    const here = dirname(fileURLToPath(import.meta.url))
    return JSON.parse(readFileSync(join(here, "codenames.json"), "utf8")).pool
  } catch {
    return { fallback: ["Dipper", "Zaphod", "Feldspar", "Bender", "Kevin", "Martha"] }
  }
})()

function shuffle(arr) {
  for (let index = arr.length - 1; index > 0; index--) {
    const swapIndex = Math.floor(Math.random() * (index + 1))
    ;[arr[index], arr[swapIndex]] = [arr[swapIndex], arr[index]]
  }
  return arr
}

const CONCURRENCY_DEFAULT = 5
const MINION_TIMEOUT_MS = 10 * 60 * 1000
const MAX_DEPTH = 3
// A report longer than this is truncated in the pushed message and spilled in
// full to a file, so the dispatcher loses nothing but isn't flooded inline.
const REPORT_INLINE_LIMIT = 1500
const SPILL_DIR = join(os.tmpdir(), "opencode-swarm-reports")

// Completion events that mean a minion is finished. session.idle is the normal
// signal; the execution.* events cover length-limited and errored minions that
// never go idle.
const COMPLETE_EVENTS = new Set([
  "session.idle",
  "session.execution.succeeded",
  "session.execution.failed",
  "session.execution.interrupted",
])

// Run a git command in `dir` and return { ok, text }. Never throws, so callers
// stay fail-open.
async function git(dir, args) {
  try {
    const { stdout } = await execFileAsync("git", ["-C", dir, ...args])
    return { ok: true, text: (stdout || "").trim() }
  } catch (error) {
    const stderr = error && error.stderr ? String(error.stderr).trim() : ""
    return { ok: false, text: stderr || (error && error.message) || "" }
  }
}

export default Plugin.define({
  id: "swarm-dispatch",
  async setup(ctx) {
    const directory = ctx.location.directory
    const swarms = new Map()

    function getSwarm(id) {
      let swarm = swarms.get(id)
      if (!swarm) {
        const poolKeys = shuffle(Object.keys(NAME_POOLS))
        const names = poolKeys.flatMap((key) => NAME_POOLS[key])
        swarm = { dispatcherID: id, minions: new Map(), usedNames: new Set(), names }
        swarms.set(id, swarm)
      }
      return swarm
    }

    // A finished minion wakes the dispatcher with its result, in its own voice. The
    // dispatcher has no sense of time, so completion must arrive, never be polled for.
    async function reportToDispatcher(swarm, rec) {
      let body = ""
      let lastFinish = ""
      try {
        const msgs = await ctx.session.context({ sessionID: rec.childID })
        for (let index = msgs.length - 1; index >= 0; index--) {
          const mm = msgs[index]
          if (mm.type !== "assistant") continue
          lastFinish = mm.finish ?? ""
          body = (mm.content ?? []).filter((part) => part.type === "text").map((part) => part.text || "").join("\n")
          break
        }
      } catch {
        body = "(could not read my output)"
      }
      if (lastFinish === "length") {
        rec.truncated = true
        try {
          const logPath = join(SPILL_DIR, "truncation-log.txt")
          const entry = `${new Date().toISOString()} ${rec.codename} ${rec.agent} ${rec.label} ${body.length}chars\n`
          writeFileSync(logPath, entry, { flag: "a" })
        } catch {}
      }
      const status = rec.killed ? "killed" : rec.timedOut ? "timed out before finishing" : rec.error ? `errored: ${rec.error}` : rec.truncated ? "truncated (token limit)" : "reporting"
      const head = `${rec.codename} (${rec.agent}) ${status} on ${rec.label}:\n\n`
      let report = body || "(no output)"
      // Long reports spill to a file: push the head plus a pointer so the dispatcher
      // can read the rest on demand, rather than swallowing it at the cut.
      if (body && body.length > REPORT_INLINE_LIMIT) {
        const spill = spillReport(rec, body)
        report = spill
          ? body.slice(0, REPORT_INLINE_LIMIT) +
            `\n\n[...truncated; full ${body.length}-char report written to ${spill} -- read it for the rest.]`
          : body.slice(0, REPORT_INLINE_LIMIT) + "\n\n[...truncated; full report could not be spilled to file.]"
      }
      const text = head + report

      // Retry: the dispatcher may be mid-turn and reject the prompt. Swallowing that
      // would silently lose the result. Delete the session only once the report lands.
      let delivered = false
      for (let attempt = 0; attempt < 6; attempt++) {
        try {
          await ctx.session.prompt({ sessionID: swarm.dispatcherID, text })
          delivered = true
          break
        } catch {
          await new Promise((resolve) => setTimeout(resolve, 2000 * (attempt + 1)))
        }
      }

      if (delivered) {
        rec.reported = true
        ctx.session.remove({ sessionID: rec.childID }).catch(() => {})
        // Keep isolate records: swarm_cleanup finds their worktree via this map.
        if (!rec.isolate) swarm.minions.delete(rec.childID)
      }
    }

    function markDone(swarm, rec) {
      if (rec.done) return
      rec.done = true
      rec.finishedAt = Date.now()
      if (rec.timer) clearTimeout(rec.timer)
      if (rec.healthTimer) clearTimeout(rec.healthTimer)
      if (swarm.pending && swarm.pending.length && swarm.launch) {
        const next = swarm.pending.shift()
        swarm.launch(next, next.index).catch(() => {})
      }
      reportToDispatcher(swarm, rec)
    }

    function pickCodename(swarm) {
      const free = swarm.names.find((name) => !swarm.usedNames.has(name))
      if (free) {
        swarm.usedNames.add(free)
        return free
      }
      // Names are session-scoped: never freed per-minion. Exhaustion means a
      // fan-out wider than the whole pool.
      return null
    }

    async function depthOf(sessionID) {
      let depth = 0
      let cur = sessionID
      for (let index = 0; index < MAX_DEPTH + 2 && cur; index++) {
        try {
          const info = await ctx.session.get({ sessionID: cur })
          cur = info?.parentID
          if (cur) depth++
          else break
        } catch {
          break
        }
      }
      return depth
    }

    await ctx.tool.transform((editor) => {
      editor.add({
        name: "swarm_dispatch",
        description:
          "Fan out subagent minions in PARALLEL as child sessions and return " +
          "immediately (non-blocking; you stay reachable while they run). Each " +
          "minion gets a themed codename shown in its session title. Read-only " +
          "minions (reviewers/analysts) run on the main tree; set isolate:true " +
          "for write-capable authors to get a git worktree (default for writers). " +
          "Minions edit files directly, no GodotIQ needed. Each minion reports " +
          "back to you automatically when it finishes, in its own voice.",
        input: {
          type: "object",
          properties: {
            minions: {
              type: "array",
              items: {
                type: "object",
                properties: {
                  agent: { type: "string", description: "agent id, e.g. code-quality, gdscript-implementer" },
                  task: { type: "string", description: "the brief for this minion" },
                  label: { type: "string", description: "short task label for the session title, e.g. SH-254" },
                  isolate: { type: "boolean", description: "true = give this WRITER its own git worktree. Default for writers." },
                },
                required: ["agent", "task", "label"],
              },
              description: "the minions to dispatch in parallel",
            },
            concurrency: { type: "integer", description: `max concurrent minions (default ${CONCURRENCY_DEFAULT})` },
          },
          required: ["minions"],
        },
        async execute(args, context) {
          const dispatcherID = context.sessionID

          if ((await depthOf(dispatcherID)) >= MAX_DEPTH) {
            return { content: `Refused: dispatch depth reaches the cap (${MAX_DEPTH}). A minion may not spawn a deep chain of sub-minions.` }
          }

          const swarm = getSwarm(dispatcherID)
          const cap = args.concurrency ?? CONCURRENCY_DEFAULT
          const dispatched = []
          const queue = [...args.minions]

          async function launch(minion, index) {
            const codename = pickCodename(swarm)
            if (!codename) {
              return {
                label: minion.label,
                error:
                  "codename pool exhausted; names are session-scoped, so this fan-out is wider than the whole pool.",
              }
            }
            const title = `${minion.label} (${codename})`
            let dir = directory
            let worktreePath = null
            let branch = null

            if (minion.isolate) {
              const wt = await makeWorktree(directory, codename, minion.label, minion.task)
              if (wt.error) return { codename, label: minion.label, error: wt.error }
              dir = wt.path
              worktreePath = wt.path
              branch = wt.branch
              // Mirror .opencode/ and AGENTS.md so the worktree has agent defs and skills.
              mirrorOpenCode(directory, dir)
            }

            // Validate the agent exists before creating a session that will never start.
            const agentLocal = join(dir, ".opencode", "agents", `${minion.agent}.md`)
            const agentGlobal = join(os.homedir(), ".config", "opencode", "agents", `${minion.agent}.md`)
            const agentMinions = join(directory, "..", "volley-ai", "minions", `${minion.agent}.md`)
            let agentFound = false
            let foundInMinions = false
            try { readFileSync(agentLocal); agentFound = true } catch {}
            try { readFileSync(agentGlobal); agentFound = true } catch {}
            try { readFileSync(agentMinions); foundInMinions = true; agentFound = true } catch {}
            if (!agentFound) {
              return { codename, label: minion.label, error: `agent "${minion.agent}" not found, check the agent name` }
            }
            // Auto-symlink: if the agent lives only in volley-ai/minions/, mirror it
            // into .opencode/agents/ so opencode's sub-agent resolution finds it.
            if (foundInMinions && !existsSync(agentLocal)) {
              try {
                mkdirSync(join(dir, ".opencode", "agents"), { recursive: true })
                symlinkSync(agentMinions, agentLocal)
              } catch {}
            }

            let childID
            try {
              const res = await ctx.session.create({
                parentID: dispatcherID,
                title,
                agent: minion.agent,
                location: { directory: dir },
              })
              childID = res?.id
            } catch (error) {
              return { codename, label: minion.label, error: `session.create failed: ${error}` }
            }
            if (!childID) return { codename, label: minion.label, error: "no child session id returned" }

            const rec = { codename, label: minion.label, agent: minion.agent, childID, dir, worktreePath, branch, isolate: !!minion.isolate, startedAt: Date.now(), done: false }
            swarm.minions.set(childID, rec)

            // Fire and don't await; the result comes back via reportToDispatcher.
            // If the prompt itself fails the minion never starts, so auto-report the error.
            ctx.session
              .prompt({ sessionID: childID, text: minion.task })
              .catch((error) => {
                rec.error = `prompt failed: ${error}`
                markDone(swarm, rec)
              })

            // A hung child never goes idle, so it would hold its slot forever; abort on timeout.
            rec.timer = setTimeout(() => {
              if (rec.done) return
              ctx.session.interrupt({ sessionID: childID, resume: false }).catch(() => {})
              rec.timedOut = true
              markDone(swarm, rec)
            }, MINION_TIMEOUT_MS)

            // Early dead-session check: if no assistant message appears within 30 s,
            // the agent likely wasn't resolved by opencode (file exists on disk but
            // wasn't loaded). Abort fast instead of waiting for the full timeout.
            rec.healthTimer = setTimeout(async () => {
              if (rec.done) return
              try {
                const msgs = await ctx.session.context({ sessionID: childID })
                const hasOutput = msgs.some((mm) => mm.type === "assistant")
                rec.hasOutput = hasOutput
                if (!hasOutput) {
                  await ctx.session.interrupt({ sessionID: childID, resume: false }).catch(() => {})
                  rec.error = `agent produced no output after 30 s; opencode may not have found the agent file. Check .opencode/agents/${minion.agent}.md`
                  markDone(swarm, rec)
                }
              } catch {}
            }, 30000)

            return rec
          }

          const initial = queue.splice(0, cap)
          const results = await Promise.all(initial.map((minion, index) => launch(minion, index)))
          for (const result of results) {
            dispatched.push(
              result.error
                ? `  ${result.codename ?? "(no name)"} (${result.label}): FAILED to launch, ${result.error}`
                : `  ${result.codename} (${result.agent}) -> ${result.label}` + (result.isolate ? ` [worktree ${result.branch}]` : "")
            )
          }
          // Overflow waits for slots; the event handler launches it via swarm.launch.
          swarm.pending = queue.map((minion, position) => ({ ...minion, index: cap + position }))
          swarm.launch = launch

          const queued = swarm.pending.length
          return {
            content:
              `Dispatched ${initial.length} minion(s) in parallel (cap ${cap}):\n` +
              dispatched.join("\n") +
              (queued ? `\n  + ${queued} queued, launching as slots free.` : "") +
              `\n\nKeep working; each minion reports back to you when it finishes.`,
          }
        },
      })

      editor.add({
        name: "swarm_cleanup",
        description:
          "Remove the git worktrees created for isolate:true minions, after their " +
          "branches are landed or abandoned. Never removes a worktree with " +
          "uncommitted or unmerged work. Falls back to DB scan when the in-memory " +
          "state is stale (e.g. after a session restart).",
        input: { type: "object", properties: {}, additionalProperties: false },
        async execute(_args, context) {
          const cleaned = []
          const dispID = context.sessionID

          // In-memory pass: clean tracked worktrees.
          const swarm = swarms.get(dispID)
          if (swarm) {
            for (const minion of swarm.minions.values()) {
              if (!minion.worktreePath) continue
              const removal = await removeWorktree(directory, minion.worktreePath)
              cleaned.push(`  ${minion.codename}: ${removal}`)
              if (removal.startsWith("removed")) swarm.minions.delete(minion.childID)
            }
          }

          // DB fallback: scan for orphaned child sessions and their worktrees.
          try {
            const res = await ctx.session.list()
            const sessions = res?.data ?? []
            let dbCleaned = 0
            for (const session of sessions) {
              if (session.parentID !== dispID) continue
              try { await ctx.session.remove({ sessionID: session.id }) } catch {}
              dbCleaned++
            }
            if (dbCleaned) cleaned.push(`  db: deleted ${dbCleaned} orphaned child session(s)`)

            // Scan for worktrees on disk that belong to now-dead children.
            const known = new Set()
            if (swarm) for (const minion of swarm.minions.values()) {
              if (minion.worktreePath) known.add(minion.worktreePath)
            }
            for (const session of sessions) {
              if (session.parentID !== dispID) continue
              const name = session.title?.replace(/\s*\([^)]+\)\s*$/, "").toLowerCase().replace(/[^a-z0-9]+/g, "-")
              const wtPath = `${directory}/../volley-${name}`
              if (known.has(wtPath)) continue
              try {
                const removal = await removeWorktree(directory, wtPath)
                if (removal.startsWith("removed")) cleaned.push(`  worktree: ${removal}`)
              } catch {}
            }
          } catch {}

          return { content: cleaned.length ? "Cleanup:\n" + cleaned.join("\n") : "Nothing to clean." }
        },
      })

      editor.add({
        name: "swarm_status",
        description:
          "Show the status of all dispatched minions. " +
          "Returns a table with codename, agent, label, state, elapsed time, and any error.",
        input: { type: "object", properties: {}, additionalProperties: false },
        async execute(_args, context) {
          const swarm = swarms.get(context.sessionID)
          if (!swarm || swarm.minions.size === 0) return { content: "No minion state for this session." }
          const rows = []
          for (const rec of swarm.minions.values()) {
            let state = "running"
            if (rec.done && rec.timedOut) state = "timeout"
            else if (rec.done && rec.error) state = "errored"
            else if (rec.done && rec.reported) state = "reported"
            else if (rec.done) state = "done"
            const ms = (Date.now() - rec.startedAt) / 1000
            const elapsed = rec.startedAt ? `${Math.round(ms)}s` : "-"
            const err = rec.error ?? ""
            let detail = ""
            if (!rec.done && ms < 30) detail = " (waiting for first output)"
            else if (!rec.done && rec.hasOutput === false) detail = " (no output, may be stalled)"
            else if (!rec.done && rec.hasOutput) detail = " (working)"
            rows.push(`  ${rec.codename}  ${rec.agent}  ${rec.label}  ${state}  ${elapsed}${err ? "  " + err : ""}${detail}`)
          }
          return { content: "Swarm minions:\n" + rows.join("\n") }
        },
      })

      editor.add({
        name: "swarm_tail",
        description: "Read the last 5 messages from a minion session by codename.",
        input: {
          type: "object",
          properties: { codename: { type: "string", description: "the codename of the minion to tail" } },
          required: ["codename"],
        },
        async execute(args, context) {
          const swarm = swarms.get(context.sessionID)
          if (!swarm) return { content: "No swarm state for this session." }
          let found = null
          for (const minion of swarm.minions.values()) {
            if (minion.codename === args.codename) {
              found = minion
              break
            }
          }
          if (!found) return { content: "no minion with that codename" }
          try {
            const msgs = await ctx.session.context({ sessionID: found.childID })
            const tail = msgs.slice(-5)
            return {
              content: tail
                .map((mm) => {
                  const role = mm.type ?? "unknown"
                  const texts = (mm.content ?? [])
                    .filter((part) => part.type === "text")
                    .map((part) => part.text || "")
                  return `${role}: ${texts.join("\n").slice(0, 500)}`
                })
                .join("\n---\n"),
            }
          } catch (error) {
            return { content: `failed to read messages: ${error}` }
          }
        },
      })

      editor.add({
        name: "swarm_kill",
        description: "Kill a running minion by codename. Aborts its session, removes its worktree if isolated, and cleans up. Falls back to DB and filesystem cleanup when the minion is not in the current swarm state (e.g. after a restart).",
        input: {
          type: "object",
          properties: { codename: { type: "string", description: "the codename of the minion to kill" } },
          required: ["codename"],
        },
        async execute(args, context) {
          const swarm = swarms.get(context.sessionID)
          let found = null
          if (swarm) {
            for (const minion of swarm.minions.values()) {
              if (minion.codename === args.codename) {
                found = minion
                break
              }
            }
          }
          if (found) {
            found.killed = true
            try { await ctx.session.interrupt({ sessionID: found.childID, resume: false }) } catch {}
            try { await ctx.session.remove({ sessionID: found.childID }) } catch {}
            if (found.worktreePath) {
              try { await removeWorktree(directory, found.worktreePath) } catch {}
            }
            found.done = true
            if (found.timer) clearTimeout(found.timer)
            swarm.minions.delete(found.childID)
            return { content: `killed ${args.codename} (${found.label})` }
          }
          // Fallback: scan DB and filesystem for orphaned sessions and worktrees
          // matching this codename.
          try {
            const res = await ctx.session.list()
            const sessions = res?.data ?? []
            let cleaned = 0
            for (const session of sessions) {
              if (!session.title?.includes(`${args.codename} (`)) continue
              try { await ctx.session.remove({ sessionID: session.id }) } catch {}
              cleaned++
            }
            if (cleaned) return { content: `killed ${args.codename}: cleaned ${cleaned} orphaned session(s)` }
          } catch {}
          // Last resort: check for stale worktree on disk
          const paths = [`${directory}/../volley-${args.codename.toLowerCase()}`]
          for (const orphanPath of paths) {
            try {
              await removeWorktree(directory, orphanPath)
              return { content: `killed ${args.codename}: removed orphaned worktree at ${orphanPath}` }
            } catch {}
          }
          return { content: `no minion, orphaned session, or worktree found for ${args.codename}` }
        },
      })
    })

    // Watch the event stream for minion completion; report back when done.
    const controller = new AbortController()
    void (async () => {
      for await (const event of ctx.event.subscribe({ signal: controller.signal })) {
        const sid = event.data?.sessionID
        if (!sid) continue
        for (const swarm of swarms.values()) {
          const rec = swarm.minions.get(sid)
          if (!rec || rec.done) continue

          if (COMPLETE_EVENTS.has(event.type)) {
            markDone(swarm, rec)
            continue
          }

          // Fallback: terminal finish reason on any other event from this minion.
          try {
            const msgs = await ctx.session.context({ sessionID: rec.childID })
            const last = msgs[msgs.length - 1]
            if (last && last.type === "assistant" && ["stop", "length", "content_filter", "error"].includes(last.finish)) {
              markDone(swarm, rec)
            }
          } catch {}
        }
      }
    })()

    return () => controller.abort()
  },
})

function safeToken(value) {
  return String(value).toLowerCase().replace(/^sh-/, "").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "")
}

function spillReport(rec, body) {
  try {
    mkdirSync(SPILL_DIR, { recursive: true })
    const name = `${safeToken(rec.codename) || "minion"}-${safeToken(rec.label) || "report"}-${rec.childID}.txt`
    const path = join(SPILL_DIR, name)
    writeFileSync(path, `${rec.codename} (${rec.agent}) on ${rec.label}\n\n${body}`, "utf8")
    return path
  } catch {
    return null
  }
}

async function makeWorktree(mainTree, codename, label, task) {
  const slug = safeToken(label)
  const name = safeToken(codename) || "minion"
  const path = `${mainTree}/../volley-${name}`
  const branch = `feature/${slug || name}`
  const result = await git(mainTree, ["worktree", "add", path, "-b", branch])
  if (result.ok) return { path, branch }
  return { error: `git worktree add failed: ${result.text}` }
}

// Mirror .opencode/ (agents + skills) and AGENTS.md from the main tree into the
// worktree so isolated minions find their agent definitions and skill files.
function mirrorOpenCode(mainTree, worktreePath) {
  const sources = [
    { from: join(mainTree, ".opencode"), to: join(worktreePath, ".opencode") },
    { from: join(mainTree, "AGENTS.md"), to: join(worktreePath, "AGENTS.md") },
  ]
  for (const { from, to } of sources) {
    try {
      if (existsSync(from) && !existsSync(to)) {
        symlinkSync(from, to)
      }
    } catch {}
  }
}

async function removeWorktree(mainTree, path) {
  // Never destroy unlanded work: refuse on uncommitted changes or unmerged commits.
  const status = await git(path, ["status", "--porcelain"])
  if (!status.ok) return `failed: ${status.text}`
  if (status.text.trim()) return `SKIPPED ${path}: uncommitted changes present`
  const unmerged = await git(path, ["log", "--oneline", "main..HEAD"])
  if (unmerged.ok && unmerged.text.trim()) return `SKIPPED ${path}: branch has unmerged commits (land or abandon it first)`
  const rm = await git(mainTree, ["worktree", "remove", path])
  if (rm.ok) return `removed ${path}`
  return `failed: ${rm.text}`
}
