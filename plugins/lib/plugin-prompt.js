// Every prompt our plugins send into the user's session goes through here, so a transcript can tell it from the user's own words.

export const PLUGIN_MARK = "volleyPlugin"

export function promptAsPlugin(context, sessionID, text) {
  return context.session.prompt({ sessionID, text, metadata: { [PLUGIN_MARK]: true } })
}

export function isPluginPrompt(message) {
  return Boolean(message.metadata?.[PLUGIN_MARK])
}
