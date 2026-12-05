return {
  name = "ipython",
  category = "repl",
  mode = "detect",
  programs = { "ipython", "ipython3" },
  requires_dir = true,
  summary = "Interactive Python REPL inside trusted directories (omits -c, -m, -i)",
  security_notes = "Requires `dir` and omits code-execution flags (-c, -m, -i) so restarting only opens a clean interactive prompt.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "ipython requires `dir` (set global `dir` or `overrides.ipython.dir`)"
    end
    return {
      command = { "ipython" },
      dir = target_dir,
      detect = true,
      flags = {
        ["--no-banner"] = "keep",
        ["--no-confirm-exit"] = "keep",
      },
    }
  end,
}
