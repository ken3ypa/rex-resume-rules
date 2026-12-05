return {
  name = "lazygit",
  category = "tui",
  mode = "detect",
  programs = { "lazygit" },
  requires_dir = false,
  summary = "Interactive Git TUI (keeps layout/filter flags; omits custom config/work-tree flags)",
  security_notes = "Omits --use-config-file, --git-dir, and --work-tree to avoid loading untrusted configs.",
  build = function(ctx)
    local rule = {
      command = { "lazygit" },
      detect = true,
      flags = {
        ["--debug"] = "keep",
        ["-d"] = "keep",
        ["--filter"] = { "keep", values = 1 },
        ["-f"] = { "keep", values = 1 },
        ["--screen-mode"] = { "keep", values = 1 },
        ["-sm"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
