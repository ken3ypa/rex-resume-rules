return {
  name = "gitui",
  category = "tui",
  mode = "detect",
  programs = { "gitui" },
  requires_dir = false,
  summary = "Fast Rust Git TUI (keeps --watcher and --logging; omits custom config/theme paths)",
  security_notes = "Omits custom key/theme config file flags to avoid loading untrusted configs.",
  build = function(ctx)
    local rule = {
      command = { "gitui" },
      detect = true,
      flags = {
        ["--watcher"] = "keep",
        ["-l"] = "keep",
        ["--logging"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
