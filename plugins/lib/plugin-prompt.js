// Prompts our plugins send into the user's session are marked here, so none reads as something the user typed.

export const PLUGIN_MARK = "volleyPlugin"

export function promptAsPlugin(context, sessionID, text) {
  return context.session.prompt({ sessionID, text, metadata: { [PLUGIN_MARK]: true } })
}

export function isPluginPrompt(message) {
  return Boolean(message.metadata?.[PLUGIN_MARK])
}
