// Shared by the plugins that add a note to a tool result, so each prepends the same way.

// Puts text ahead of the content the agent reads from a completed tool result.
export function prependToResult(event, text) {
  const result = event.result
  const content = typeof result?.content === "string" ? result.content : ""

  event.result = { ...result, content: text + content }
}
