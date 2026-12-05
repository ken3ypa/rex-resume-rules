return {
  name = "ncdu",
  category = "tui",
  mode = "detect",
  programs = { "ncdu" },
  requires_dir = false,
  summary = "NCurses disk usage analyzer (keeps read-only / display flags)",
  security_notes = "Keeps read-only and display flags only; omits -o/-f file export/import flags.",
  build = function(ctx)
    local rule = {
      command = { "ncdu" },
      detect = true,
      flags = {
        ["-r"] = "keep",
        ["-rr"] = "keep",
        ["-x"] = "keep",
        ["--color"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
