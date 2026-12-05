return {
  name = "btop",
  category = "monitoring",
  mode = "detect",
  programs = { "btop" },
  requires_dir = false,
  summary = "Resource monitor TUI (keeps preset, update interval, and display flags)",
  security_notes = "Read-only monitoring flags only.",
  build = function(ctx)
    local rule = {
      command = { "btop" },
      detect = true,
      flags = {
        ["--low-color"] = "keep",
        ["-l"] = "keep",
        ["--preset"] = { "keep", values = 1 },
        ["-p"] = { "keep", values = 1 },
        ["--update"] = { "keep", values = 1 },
        ["-u"] = { "keep", values = 1 },
        ["--utf-force"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
