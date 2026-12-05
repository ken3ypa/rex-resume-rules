return {
  name = "tig",
  category = "tui",
  mode = "detect",
  programs = { "tig" },
  requires_dir = false,
  summary = "Text-mode interface for Git",
  security_notes = "Matches bare tig with read-only display flags only.",
  build = function(ctx)
    local rule = {
      command = { "tig" },
      detect = true,
      flags = {
        ["--all"] = "keep",
        ["--first-parent"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
