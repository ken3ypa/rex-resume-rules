return {
  name = "harlequin",
  category = "tui",
  mode = "detect",
  programs = { "harlequin" },
  requires_dir = true,
  summary = "Terminal SQL IDE inside a trusted directory (keeps adapter/read-only/theme flags)",
  security_notes = "Requires `dir` and omits custom init/config flags. Does not preserve database credential environment variables.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "harlequin requires `dir` (set global `dir` or `overrides.harlequin.dir`)"
    end
    return {
      command = { "harlequin" },
      dir = target_dir,
      detect = true,
      flags = {
        ["-a"] = { "keep", values = 1 },
        ["--adapter"] = { "keep", values = 1 },
        ["-r"] = "keep",
        ["--read-only"] = "keep",
        ["-t"] = { "keep", values = 1 },
        ["--theme"] = { "keep", values = 1 },
      },
    }
  end,
}
