import { Plugin } from "@opencode/plugin"

export default Plugin.define({
  id: "godotiq-guards",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      const tool = event.tool
      if (!tool || !tool.startsWith("godotiq_")) return

      const args = event.input ?? {}
      const path = args.path ?? args.file ?? args.scene ?? args.expected_scene ?? ""
      if (typeof path !== "string" || path.length === 0) return

      const segments = path.replace(/^res:\/\//, "").split("/")
      const touchesDotDir = segments.some(s => s.length > 0 && s.startsWith("."))

      if (touchesDotDir) {
        throw new Error(
          `GodotIQ tool "${tool}" blocked: path "${path}" accesses a hidden/dot directory. ` +
          "GodotIQ is for game files (scenes, scripts, assets), not config directories."
        )
      }
    })
  },
})
