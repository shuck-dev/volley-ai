// The brief plugins stay off until their battle passes, because the plugins folder is loaded live.

export const SWITCH = "VOLLEY_BRIEF_PLUGINS"

export function briefPluginsOn() {
  return process.env[SWITCH] === "1"
}
