return {
  name = "bottom",
  category = "monitoring",
  mode = "detect",
  programs = { "btm" },
  requires_dir = false,
  summary = "Cross-platform graphical process/system monitor (`btm`)",
  security_notes = "Read-only monitoring and display flags only; omits --config_location.",
  build = function(ctx)
    local rule = {
      command = { "btm" },
      detect = true,
      flags = {
        ["-b"] = "keep",
        ["--basic"] = "keep",
        ["--battery"] = "keep",
        ["-g"] = "keep",
        ["--group_processes"] = "keep",
        ["-r"] = { "keep", values = 1 },
        ["--rate"] = { "keep", values = 1 },
        ["-t"] = "keep",
        ["--tree"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
