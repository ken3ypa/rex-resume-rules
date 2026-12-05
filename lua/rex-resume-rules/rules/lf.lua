return {
  name = "lf",
  category = "tui",
  mode = "detect",
  programs = { "lf" },
  requires_dir = false,
  summary = "Terminal file manager (`lf`, resumes in the pane's working directory)",
  security_notes = "Omits -command, -config, and -selection-path so restarts never execute commands or write files.",
  build = function(ctx)
    local rule = {
      command = { "lf" },
      detect = true,
      flags = {
        ["-single"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
