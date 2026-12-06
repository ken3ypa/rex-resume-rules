return {
  name = "posting",
  category = "tui",
  mode = "detect",
  programs = { "posting" },
  requires_dir = true,
  summary = "Modern terminal HTTP client TUI inside a trusted project directory",
  security_notes = "Requires `dir` and omits --env/--config flags so secrets or external config files are not loaded automatically.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "posting requires `dir` (set global `dir` or `overrides.posting.dir`)"
    end
    return {
      command = { "posting" },
      dir = target_dir,
      detect = true,
      flags = {
        ["--reload"] = "keep",
      },
    }
  end,
}
