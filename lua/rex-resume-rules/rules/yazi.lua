return {
  name = "yazi",
  category = "tui",
  mode = "detect",
  programs = { "yazi" },
  requires_dir = false,
  summary = "Terminal file manager (resumes in the pane's working directory)",
  security_notes = "Omits --chooser-file and --cwd-file so restarts never write arbitrary files.",
  build = function(ctx)
    local rule = {
      command = { "yazi" },
      detect = true,
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
