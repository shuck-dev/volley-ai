// Swarm dispatch for OpenCode runs parallel, non-blocking subagents that report back to the dispatcher when done.
// It fills the gap left by the native task tool, which is sequential and blocking, and SWARM-DISPATCH-SCOPE.md holds the design.

import { Plugin } from "@opencode/plugin"
import { readFileSync, writeFileSync, mkdirSync, symlinkSync, existsSync, realpathSync, readlinkSync, unlinkSync } from "node:fs"
import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { fileURLToPath } from "node:url"
import { dirname, join, resolve } from "node:path"
import os from "node:os"

import { promptAsPlugin } from "./lib/plugin-prompt.js"

const execFileAsync = promisify(execFile)

// The pool is canonical data in codenames.json, per feedback_sub_agent_codenames, so it is not hardcoded here to drift.
const NAME_POOLS = (() => {
  try {
    const here = dirname(fileURLToPath(import.meta.url))

    return JSON.parse(readFileSync(join(here, "codenames.json"), "utf8")).pool
  } catch {
    return { fallback: ["Dipper", "Zaphod", "Feldspar", "Bender", "Kevin", "Martha"] }
  }
})()

function shuffle(array) {
  for (let index = array.length - 1; index > 0; index--) {
    const swapIndex = Math.floor(Math.random() * (index + 1))
    ;[array[index], array[swapIndex]] = [array[swapIndex], array[index]]
  }

  return array
}

const CONCURRENCY_DEFAULT = 5
// Long capture, git hook and artifact publish runs can outlast ten minutes, and a minion waiting on one is alive rather than hung.
export const MINION_TIMEOUT_MS = 30 * 60 * 1000
const MAX_DEPTH = 3
const DELIVERY_ATTEMPTS = 6
const DELIVERY_BACKOFF_MS = 2000
const HEALTH_CHECK_MS = 30000
const TAIL_MESSAGE_COUNT = 5
const TAIL_TEXT_LIMIT = 500
// A report longer than this is truncated in the pushed message and spilled in full to a file.
// The dispatcher loses nothing and is not flooded inline.
const REPORT_INLINE_LIMIT = 1500
const SPILL_DIR = join(os.tmpdir(), "opencode-swarm-reports")

// Completion candidates still need a background-work check before the minion counts as finished.
// An execution that failed or was interrupted is terminal on its own.
const COMPLETION_EVENTS = new Set(["session.idle", "session.execution.succeeded"])
const TERMINAL_EVENTS = new Set(["session.execution.failed", "session.execution.interrupted"])

// Runs a git command in `dir` and returns { ok, text }.
// It never throws, so callers stay fail-open.
async function git(dir, args) {
  try {
    const { stdout } = await execFileAsync("git", ["-C", dir, ...args])

    return { ok: true, text: (stdout || "").trim() }
  } catch (error) {
    const stderr = error && error.stderr ? String(error.stderr).trim() : ""

    return { ok: false, text: stderr || (error && error.message) || "" }
  }
}

// Every page of sessions, since the server returns only the newest 50 per call.
async function listSessions(context) {
  const sessions = []
  let cursor

  do {
    const page = await context.session.list(cursor ? { cursor } : {})
    const data = page?.data ?? []
    sessions.push(...data)
    cursor = data.length ? page.cursor?.next : undefined
  } while (cursor)

  return sessions
}

// OpenCode 2.6.7 gives a child session its parent's directory, so only the prompt names the worktree.
function taskText(task, worktreePath, mainTree) {
  if (!worktreePath) return task

  return (
    `Work only in the git worktree ${resolve(worktreePath)}. ` +
    `Your session starts in the main tree, so give file tools absolute paths under that worktree, ` +
    `and start each shell command with cd into it. ` +
    `A path in the task under the main tree ${resolve(mainTree)} means the same file under the worktree.\n\n${task}`
  )
}

const POOL_NAMES = new Set(Object.values(NAME_POOLS).flat())

// Only a pool name counts, so a native subagent's session is never taken for a minion's.
function titleCodename(title) {
  const codename = title?.match(/\(([^()]+)\)$/)?.[1]

  return POOL_NAMES.has(codename) ? codename : null
}

function samePath(first, second) {
  const canonical = (path) => (existsSync(path) ? realpathSync(path) : resolve(path))

  return canonical(first) === canonical(second)
}

export default Plugin.define({
  id: "swarm-dispatch",
  async setup(context) {
    const directory = context.location.directory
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

    // A finished minion wakes the dispatcher with its result, in its own voice.
    // The dispatcher has no sense of time, so completion must arrive, never be polled for.
    async function reportToDispatcher(swarm, rec) {
      let body = ""
      let lastFinish = ""
      try {
        const messages = await context.session.context({ sessionID: rec.childID })

        for (let index = messages.length - 1; index >= 0; index--) {
          const message = messages[index]

          if (message.type !== "assistant") continue
          lastFinish = message.finish ?? ""
          body = (message.content ?? []).filter((part) => part.type === "text").map((part) => part.text || "").join("\n")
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

      // Long reports spill to a file, and the head plus a pointer is pushed.
      // The dispatcher reads the rest on demand rather than swallowing it at the cut.
      if (body && body.length > REPORT_INLINE_LIMIT) {
        const spill = spillReport(rec, body)
        report = spill
          ? body.slice(0, REPORT_INLINE_LIMIT) +
            `\n\n[...truncated; full ${body.length}-char report written to ${spill} -- read it for the rest.]`
          : body.slice(0, REPORT_INLINE_LIMIT) + "\n\n[...truncated; full report could not be spilled to file.]"
      }
      const text = head + report

      // The dispatcher may be mid-turn and reject the prompt, and swallowing that would silently lose the result, so retry.
      // Delete the session only once the report lands.
      let delivered = false

      for (let attempt = 0; attempt < DELIVERY_ATTEMPTS; attempt++) {
        try {
          await promptAsPlugin(context, swarm.dispatcherID, text)
          delivered = true
          break
        } catch {
          await new Promise((resolve) => setTimeout(resolve, DELIVERY_BACKOFF_MS * (attempt + 1)))
        }
      }

      if (delivered) {
        rec.reported = true
        context.session.remove({ sessionID: rec.childID }).catch(() => {})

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

    // A worktree unlocked by hand may still be in use by a minion of this process.
    function holderOf(worktreePath) {
      for (const swarm of swarms.values()) {
        for (const rec of swarm.minions.values()) {
          if (!rec.worktreePath || !samePath(rec.worktreePath, worktreePath)) continue

          return `${rec.codename} on ${rec.label}, dispatched by session ${swarm.dispatcherID}, holds it`
        }
      }

      return null
    }

    function pickCodename(swarm) {
      const free = swarm.names.find((name) => !swarm.usedNames.has(name))

      if (free) {
        swarm.usedNames.add(free)

        return free
      }

      // Names are session-scoped and never freed per minion.
      // Exhaustion means a fan-out wider than the whole pool.
      return null
    }

    async function depthOf(sessionID) {
      let depth = 0
      let current = sessionID

      for (let index = 0; index < MAX_DEPTH + 2 && current; index++) {
        try {
          const info = await context.session.get({ sessionID: current })
          current = info?.parentID

          if (current) depth++
          else break
        } catch {
          break
        }
      }

      return depth
    }

    await context.tool.transform((editor) => {
      editor.add({
        name: "swarm_dispatch",
        description:
          "Fan out subagent minions in PARALLEL as child sessions and return " +
          "immediately (non-blocking; you stay reachable while they run). Each " +
          "minion gets a themed codename shown in its session title. Read-only " +
          "minions (reviewers/analysts) run on the main tree; set isolate:true " +
          "for write-capable authors to get a git worktree (default for writers). " +
          "Minions edit files directly. Each minion reports " +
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
        async execute(args, toolContext) {
          const dispatcherID = toolContext.sessionID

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
              const wt = await makeWorktree(directory, codename, minion.label, dispatcherID)

              if (wt.error) return { codename, label: minion.label, error: wt.error }
              dir = wt.path
              worktreePath = wt.path
              branch = wt.branch
              // Mirror .opencode/ and AGENTS.md so the worktree has agent defs and skills.
              mirrorOpenCode(directory, dir)
            }

            // A worktree with no record would stay locked with nothing to remove it.
            async function failLaunch(error) {
              const removal = worktreePath ? await removeWorktree(directory, worktreePath, dispatcherID, true) : ""
              const left = removal && !removal.startsWith("removed") ? `; its worktree stays: ${removal}` : ""

              return { codename, label: minion.label, error: `${error}${left}` }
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
              return failLaunch(`agent "${minion.agent}" not found, check the agent name`)
            }

            // An agent that lives only in volley-ai/minions/ is mirrored into .opencode/agents/ with a symlink.
            // That is where opencode's sub-agent resolution finds it.
            if (foundInMinions && !existsSync(agentLocal)) {
              try {
                mkdirSync(join(dir, ".opencode", "agents"), { recursive: true })
                symlinkSync(agentMinions, agentLocal)
              } catch {}
            }

            let childID
            try {
              const res = await context.session.create({
                parentID: dispatcherID,
                title,
                agent: minion.agent,
                location: { directory: dir },
              })
              childID = res?.id
            } catch (error) {
              return failLaunch(`session.create failed: ${error}`)
            }

            if (!childID) return failLaunch("no child session id returned")

            const rec = { codename, label: minion.label, agent: minion.agent, childID, dir, worktreePath, branch, isolate: !!minion.isolate, startedAt: Date.now(), done: false, backgroundPending: false }
            swarm.minions.set(childID, rec)

            // Fire and do not await, because the result comes back via reportToDispatcher.
            // If the prompt itself fails the minion never starts, so auto-report the error.
            context.session
              .prompt({ sessionID: childID, text: taskText(minion.task, worktreePath, directory) })
              .catch((error) => {
                rec.error = `prompt failed: ${error}`
                markDone(swarm, rec)
              })

            // A hung child never goes idle and would hold its slot forever, so abort on timeout.
            rec.timer = setTimeout(() => {
              if (rec.done) return
              context.session.interrupt({ sessionID: childID, resume: false }).catch(() => {})
              rec.timedOut = true
              markDone(swarm, rec)
            }, MINION_TIMEOUT_MS)

            // Early dead-session check for an assistant message that never appears, which means opencode did not load an agent file that exists on disk.
            // Abort fast instead of waiting for the full timeout.
            rec.healthTimer = setTimeout(async () => {
              if (rec.done) return
              try {
                const messages = await context.session.context({ sessionID: childID })
                const hasOutput = messages.some((message) => message.type === "assistant")
                rec.hasOutput = hasOutput

                if (!hasOutput) {
                  await context.session.interrupt({ sessionID: childID, resume: false }).catch(() => {})
                  rec.error = `agent produced no output after ${HEALTH_CHECK_MS / 1000} s; opencode may not have found the agent file. Check .opencode/agents/${minion.agent}.md`
                  markDone(swarm, rec)
                }
              } catch {}
            }, HEALTH_CHECK_MS)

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
          // Overflow waits for slots, and the event handler launches it via swarm.launch.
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
          "uncommitted or unmerged work, or one locked by a dispatcher that holds " +
          "no record of it here. Falls back to DB scan when the in-memory " +
          "state is stale (e.g. after a session restart).",
        input: { type: "object", properties: {}, additionalProperties: false },
        async execute(_args, toolContext) {
          const cleaned = []
          const dispID = toolContext.sessionID

          // In-memory pass: clean tracked worktrees.
          const swarm = swarms.get(dispID)

          if (swarm) {
            for (const minion of swarm.minions.values()) {
              if (!minion.worktreePath) continue

              if (!minion.done) {
                cleaned.push(`  ${minion.codename}: SKIPPED ${minion.worktreePath}: still running`)
                continue
              }
              const removal = await removeWorktree(directory, minion.worktreePath, swarm.dispatcherID, true)
              cleaned.push(`  ${minion.codename}: ${removal}`)

              if (removal.startsWith("removed")) swarm.minions.delete(minion.childID)
            }
          }

          // DB fallback: scan for orphaned child sessions and their worktrees.
          try {
            const sessions = await listSessions(context)
            let dbCleaned = 0

            // Scan for worktrees on disk that belong to now-dead children.
            const known = new Set()

            if (swarm) for (const minion of swarm.minions.values()) {
              if (minion.worktreePath) known.add(minion.worktreePath)
            }

            for (const session of sessions) {
              if (session.parentID !== dispID) continue
              if (swarm?.minions.get(session.id)?.done === false) continue

              const codename = titleCodename(session.title)

              if (!codename) continue
              const wtPath = worktreePathFor(directory, codenameToken(codename))

              if (existsSync(wtPath)) {
                if (!known.has(wtPath)) {
                  const holder = holderOf(wtPath)
                  const removal = holder ? `SKIPPED ${wtPath}: ${holder}` : await removeWorktree(directory, wtPath, dispID)
                  cleaned.push(`  worktree: ${removal}`)
                }

                // The session is how a later cleanup finds this worktree.
                if (existsSync(wtPath)) continue
              }

              try {
                await context.session.remove({ sessionID: session.id })
                dbCleaned++
              } catch (error) {
                cleaned.push(`  db: could not delete session ${session.id}: ${error}`)
              }
            }

            if (dbCleaned) cleaned.push(`  db: deleted ${dbCleaned} orphaned child session(s)`)
          } catch (error) {
            cleaned.push(`  db: could not read the sessions: ${error}`)
          }

          return { content: cleaned.length ? "Cleanup:\n" + cleaned.join("\n") : "Nothing to clean." }
        },
      })

      editor.add({
        name: "swarm_status",
        description:
          "Show the status of all dispatched minions. " +
          "Returns a table with codename, agent, label, state, elapsed time, and any error.",
        input: { type: "object", properties: {}, additionalProperties: false },
        async execute(_args, toolContext) {
          const swarm = swarms.get(toolContext.sessionID)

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
            const errorMessage = rec.error ?? ""
            let detail = ""

            if (!rec.done && rec.backgroundPending) detail = " (waiting on background work)"
            else if (!rec.done && ms < HEALTH_CHECK_MS / 1000) detail = " (waiting for first output)"
            else if (!rec.done && rec.hasOutput === false) detail = " (no output, may be stalled)"
            else if (!rec.done && rec.hasOutput) detail = " (working)"
            rows.push(`  ${rec.codename}  ${rec.agent}  ${rec.label}  ${state}  ${elapsed}${errorMessage ? "  " + errorMessage : ""}${detail}`)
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
        async execute(args, toolContext) {
          const swarm = swarms.get(toolContext.sessionID)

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
            const messages = await context.session.context({ sessionID: found.childID })
            const tail = messages.slice(-TAIL_MESSAGE_COUNT)

            return {
              content: tail
                .map((message) => {
                  const role = message.type ?? "unknown"
                  const texts = (message.content ?? [])
                    .filter((part) => part.type === "text")
                    .map((part) => part.text || "")

                  return `${role}: ${texts.join("\n").slice(0, TAIL_TEXT_LIMIT)}`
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
        description: "Kill a running minion by codename. Aborts its session, removes its worktree if isolated, and cleans up. For a minion this process holds no record of, as after a restart or reload, it interrupts and cleans up its sessions, but a worktree that is still locked stays until unlocked by hand.",
        input: {
          type: "object",
          properties: { codename: { type: "string", description: "the codename of the minion to kill" } },
          required: ["codename"],
        },
        async execute(args, toolContext) {
          const swarm = swarms.get(toolContext.sessionID)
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
            try { await context.session.interrupt({ sessionID: found.childID, resume: false }) } catch {}
            const failed = []

            // A delivered report or an earlier kill has already removed the session.
            if (!found.reported && !found.sessionRemoved) {
              try {
                await context.session.remove({ sessionID: found.childID })
                found.sessionRemoved = true
              } catch (error) {
                failed.push(`could not remove session ${found.childID}: ${error}`)
              }
            }
            let worktreeRemains = false

            if (found.worktreePath && existsSync(found.worktreePath)) {
              const removal = await removeWorktree(directory, found.worktreePath, swarm.dispatcherID, true)
              worktreeRemains = !removal.startsWith("removed")

              if (worktreeRemains) failed.push(`could not remove worktree at ${found.worktreePath}: ${removal}`)
            }
            found.done = true

            if (found.timer) clearTimeout(found.timer)
            if (found.healthTimer) clearTimeout(found.healthTimer)
            // The record of a remaining worktree is what lets swarm_cleanup find it.
            if (!worktreeRemains) swarm.minions.delete(found.childID)

            if (failed.length) return { content: `failed to kill ${args.codename} (${found.label}): ${failed.join("; ")}` }

            return { content: `killed ${args.codename} (${found.label})` }
          }
          // Fallback scan of the database and filesystem for orphaned sessions and worktrees matching this codename.
          const done = []
          const failed = []
          const orphanPath = worktreePathFor(directory, codenameToken(args.codename))

          if (existsSync(orphanPath)) {
            const holder = holderOf(orphanPath)
            const removal = holder ? `SKIPPED, ${holder}` : await removeWorktree(directory, orphanPath, toolContext.sessionID)

            if (removal.startsWith("removed")) done.push(`removed orphaned worktree at ${orphanPath}`)
            else failed.push(`could not remove orphaned worktree at ${orphanPath}: ${removal}`)
          }

          try {
            const sessions = await listSessions(context)
            let interrupted = 0
            let cleaned = 0

            for (const session of sessions) {
              // Another dispatcher may have used the same codename.
              if (session.parentID !== toolContext.sessionID) continue
              const codename = titleCodename(session.title)

              if (!codename || codenameToken(codename) !== codenameToken(args.codename)) continue
              // A tracked session is still this process's minion.
              if (findMinion(session.id)) continue

              // After a reload the minion may still be running.
              try {
                await context.session.interrupt({ sessionID: session.id, resume: false })
                interrupted++
              } catch (error) {
                failed.push(`could not interrupt session ${session.id}: ${error}`)
              }

              if (existsSync(orphanPath)) continue

              try {
                await context.session.remove({ sessionID: session.id })
                cleaned++
              } catch (error) {
                failed.push(`could not remove session ${session.id}: ${error}`)
              }
            }

            if (interrupted) done.push(`interrupted ${interrupted} session(s)`)
            if (cleaned) done.push(`cleaned ${cleaned} orphaned session(s)`)
          } catch (error) {
            failed.push(`could not list sessions: ${error}`)
          }
          if (failed.length) return { content: `failed to kill ${args.codename}: ${[...failed, ...done].join("; ")}` }
          if (done.length) return { content: `killed ${args.codename}: ${done.join("; ")}` }

          return { content: `no minion, orphaned session, or worktree found for ${args.codename}` }
        },
      })
    })

    function findMinion(sessionID) {
      for (const swarm of swarms.values()) {
        const rec = swarm.minions.get(sessionID)

        if (rec) return rec
      }

      return null
    }

    // OpenCode runs this hook just before a Session goes idle, with the background work it still owns.
    // A minion that ended its turn only to wait on a background shell is not finished, so its session must stay alive.
    let idleRegistration = null

    if (typeof context.session?.hook === "function") {
      try {
        idleRegistration = await context.session.hook("experimental.idle", (event) => {
          const rec = findMinion(event?.sessionID)

          if (!rec || rec.done) return
          rec.backgroundPending = pendingBackgroundOwned(event.background, event.sessionID)
        })
      } catch {}
    }

    // The idle hook is authoritative when present, and a running shell message is the fallback for a runtime without it.
    async function isWaitingOnBackground(rec) {
      if (rec.backgroundPending) return true
      let messages = []

      try {
        messages = await context.session.context({ sessionID: rec.childID })
      } catch {
        return false
      }

      if (rec.backgroundPending) return true

      return hasPendingShell(messages)
    }

    async function finishMinion(swarm, rec) {
      if (rec.done || rec.checking) return
      rec.checking = true

      try {
        if (await isWaitingOnBackground(rec)) return
        markDone(swarm, rec)
      } finally {
        rec.checking = false
      }
    }

    // Watch the event stream for minion completion, and report back when done.
    const controller = new AbortController()
    void (async () => {
      for await (const event of context.event.subscribe({ signal: controller.signal })) {
        const sid = event.data?.sessionID

        if (!sid) continue
        for (const swarm of swarms.values()) {
          const rec = swarm.minions.get(sid)

          if (!rec || rec.done) continue

          if (event.type === "session.execution.started") {
            rec.backgroundPending = false
            continue
          }

          if (TERMINAL_EVENTS.has(event.type)) {
            markDone(swarm, rec)
            continue
          }

          if (COMPLETION_EVENTS.has(event.type)) await finishMinion(swarm, rec)
        }
      }
    })()

    return () => {
      controller.abort()
      idleRegistration?.dispose?.()

      for (const swarm of swarms.values()) {
        for (const rec of swarm.minions.values()) {
          if (rec.timer) clearTimeout(rec.timer)
          if (rec.healthTimer) clearTimeout(rec.healthTimer)
        }
      }
    }
  },
})

// A background job entry belongs to this session when its owner is itself, not a descendant.
// Work a descendant owns wakes that descendant instead, so it does not hold this session open.
export function pendingBackgroundOwned(background, sessionID) {
  if (!Array.isArray(background) || !sessionID) return false

  return background.some((job) => job && job.sessionID === sessionID)
}

// Fallback when the idle hook is unavailable: a running shell message means the session still waits on its command.
export function hasPendingShell(messages) {
  if (!Array.isArray(messages)) return false

  return messages.some(
    (message) =>
      (message?.type === "shell" && message?.status === "running") ||
      (message?.type === "assistant" &&
        Array.isArray(message?.content) &&
        message.content.some(
          (part) =>
            part?.type === "tool" && (part?.state?.status === "running" || part?.state?.status === "pending"),
        )),
  )
}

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

function codenameToken(codename) {
  return safeToken(codename) || "minion"
}

function worktreePathFor(mainTree, token) {
  return `${mainTree}/../volley-${token}`
}

function ownerReason(dispatcherID) {
  return `swarm-dispatch session ${dispatcherID}`
}

async function makeWorktree(mainTree, codename, label, dispatcherID) {
  const slug = safeToken(label)
  const name = codenameToken(codename)
  const path = worktreePathFor(mainTree, name)
  const branch = `feature/${slug || name}`
  const lock = ["--lock", "--reason", ownerReason(dispatcherID)]
  const result = await git(mainTree, ["worktree", "add", ...lock, path, "-b", branch])

  if (result.ok) return { path, branch }
  return { error: `git worktree add failed: ${result.text}` }
}

// Mirrors .opencode/ (agents and skills) and AGENTS.md from the main tree into the worktree.
// Isolated minions then find their agent definitions and skill files.
function mirrorOpenCode(mainTree, worktreePath) {
  for (const { from, to } of mirrorLinks(mainTree, worktreePath)) {
    try {
      if (existsSync(from) && !existsSync(to)) {
        symlinkSync(from, to)
      }
    } catch {}
  }
}

function mirrorLinks(mainTree, worktreePath) {
  return [".opencode", "AGENTS.md"].map((name) => ({ from: join(mainTree, name), to: join(worktreePath, name) }))
}

function isLinkTo(path, target) {
  try {
    return readlinkSync(path) === target
  } catch {
    return false
  }
}

// Git reports these links as untracked, since volley's ".opencode/" ignores only a real directory.
function unlinkMirrors(mainTree, worktreePath) {
  const links = mirrorLinks(mainTree, worktreePath).filter(({ from, to }) => isLinkTo(to, from))

  for (const { to } of links) unlinkSync(to)

  return links.length > 0
}

// The reason a worktree is locked, or null when it is not.
async function lockOf(path) {
  const gitDir = await git(path, ["rev-parse", "--absolute-git-dir"])
  const file = join(gitDir.text, "locked")

  return existsSync(file) ? readFileSync(file, "utf8").trim() : null
}

// A lock is lifted only for the dispatcher it names, and only while that caller holds the record.
async function removeWorktree(mainTree, path, callerID, holdsRecord = false) {
  const lock = await lockOf(path)
  const isOwn = lock === ownerReason(callerID)

  if (lock !== null && !(isOwn && holdsRecord)) {
    const unlock = `git -C ${mainTree} worktree unlock ${resolve(path)}`
    const advice = isOwn
      ? `This session locked it, and the record was lost in a restart or reload. Once no minion works there, run ${unlock}`
      : `If that session has crashed, run ${unlock}`

    return `SKIPPED ${path}: locked, reason "${lock}". ${advice} and try again`
  }
  const unlinked = unlinkMirrors(mainTree, path)
  const removal = await removeUnlocked(mainTree, path, lock)

  if (unlinked && !removal.startsWith("removed")) mirrorOpenCode(mainTree, path)

  return removal
}

// Removes a worktree the caller may unlock, and locks it again if git refuses.
async function removeUnlocked(mainTree, path, lock) {
  // Never destroy unlanded work: refuse on uncommitted changes or unmerged commits.
  const status = await git(path, ["status", "--porcelain"])

  if (!status.ok) return `failed: ${status.text}`
  if (status.text.trim()) return `SKIPPED ${path}: uncommitted changes present`
  const unmerged = await git(path, ["log", "--oneline", "main..HEAD"])

  if (unmerged.ok && unmerged.text.trim()) return `SKIPPED ${path}: branch has unmerged commits (land or abandon it first)`

  if (lock !== null) await git(mainTree, ["worktree", "unlock", path])
  const rm = await git(mainTree, ["worktree", "remove", path])

  if (rm.ok) return `removed ${path}`
  if (lock !== null) await git(mainTree, ["worktree", "lock", "--reason", lock, path])
  return `failed: ${rm.text}`
}
