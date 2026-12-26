// Writes an OpenCode session in the Claude Code transcript shape, so the brief hooks judge both with one script.

import { mkdtemp, rm, writeFile } from "node:fs/promises"
import { tmpdir } from "node:os"
import { join } from "node:path"

const CHILD_SESSION = /session(?:ID)?[=:]\s*"?(ses_[A-Za-z0-9]+)/i
// Our own plugins speak to a session as if they were the user.
const PLUGIN_PROMPT =
  /^(battle-check:|state-check:|\S+ \([\w-]+\) (reporting|killed|timed out before finishing|errored:|truncated \(token limit\)))/

export const SUBAGENT_TOOLS = new Set(["subagent", "task"])

// The call as Claude Code names it: a new subagent is Agent, and a resumed one is SendMessage.
export function claudeCall(input) {
  if (input?.sessionID) return { name: "SendMessage", input: { to: input.sessionID, message: input.prompt } }

  return {
    name: "Agent",
    input: { subagent_type: input?.agent ?? input?.subagent_type, prompt: input?.prompt },
  }
}

function textOf(parts) {
  return (parts ?? []).filter((part) => part.type === "text").map((part) => part.text ?? "").join("\n")
}

function isJosh(message) {
  return message.type === "user" && !message.metadata?.automation && !PLUGIN_PROMPT.test(message.text ?? "")
}

function resultRow(part, timestamp) {
  const output = textOf(part.state?.content)
  const child = part.state?.input?.sessionID ?? output.match(CHILD_SESSION)?.[1]
  const isError = part.state?.status === "error"

  return {
    type: "user",
    timestamp,
    message: { content: [{ type: "tool_result", tool_use_id: part.id, content: output, is_error: isError }] },
    toolUseResult: child ? { agentId: child } : {},
  }
}

// OpenCode keeps one list of picks per question, in the order asked.
function answerRow(part, timestamp) {
  const answers = part.state?.metadata?.answers ?? []
  const questions = part.state?.input?.questions ?? []
  const picked = answers.map((picks, index) => [questions[index]?.question ?? String(index), picks])
  const answered = part.time?.completed

  return {
    type: "user",
    timestamp: answered ? new Date(answered).toISOString() : timestamp,
    message: { content: [{ type: "tool_result", tool_use_id: part.id, is_error: part.state?.status === "error" }] },
    toolUseResult: { answers: Object.fromEntries(picked) },
  }
}

function assistantRows(message, timestamp) {
  const rows = []

  for (const part of message.content ?? []) {
    if (part.type === "text") {
      rows.push({ type: "assistant", timestamp, message: { content: [{ type: "text", text: part.text }] } })
      continue
    }

    if (part.type !== "tool") continue
    let call = null

    if (SUBAGENT_TOOLS.has(part.name)) call = claudeCall(part.state?.input)

    if (part.name === "question") call = { name: "AskUserQuestion", input: {} }

    if (!call) continue
    rows.push({ type: "assistant", timestamp, message: { content: [{ type: "tool_use", id: part.id, ...call }] } })

    if (part.state?.status !== "completed" && part.state?.status !== "error") continue
    rows.push(part.name === "question" ? answerRow(part, timestamp) : resultRow(part, timestamp))
  }

  return rows
}

export function claudeRows(messages) {
  return messages.flatMap((message) => {
    const timestamp = new Date(message.time?.created ?? 0).toISOString()

    if (isJosh(message)) {
      return [{ type: "user", timestamp, origin: { kind: "human" }, message: { content: message.text } }]
    }

    return message.type === "assistant" ? assistantRows(message, timestamp) : []
  })
}

// Hands `use` the path of a temporary transcript, removed once it returns.
export async function withTranscript(messages, use) {
  const directory = await mkdtemp(join(tmpdir(), "claude-transcript-"))
  const path = join(directory, "transcript.jsonl")

  try {
    await writeFile(path, claudeRows(messages).map((row) => JSON.stringify(row)).join("\n"))

    return await use(path)
  } finally {
    await rm(directory, { recursive: true, force: true })
  }
}
