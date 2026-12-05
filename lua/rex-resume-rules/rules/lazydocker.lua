return {
  name = "lazydocker",
  category = "tui",
  mode = "detect",
  programs = { "lazydocker" },
  requires_dir = false,
  summary = "Interactive Docker TUI (preserves DOCKER_HOST / DOCKER_CONTEXT)",
  security_notes = "Omits -f/--file arbitrary compose path flags; keeps only read-only display/debug flags.",
  build = function(ctx)
    local rule = {
      command = { "lazydocker" },
      detect = true,
      env = {
        DOCKER_CONTEXT = "keep",
        DOCKER_HOST = "keep",
      },
      flags = {
        ["--debug"] = "keep",
        ["-d"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
