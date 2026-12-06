return {
  name = "air",
  category = "dev",
  mode = "detect",
  programs = { "air" },
  requires_dir = true,
  summary = "Go live-reload dev watcher (`air`) inside a trusted project directory",
  security_notes = "Requires `dir` and omits custom -c config file paths.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "air requires `dir` (set global `dir` or `overrides.air.dir`)"
    end
    return {
      command = { "air" },
      dir = target_dir,
      detect = true,
      flags = {
        ["-d"] = "keep",
      },
    }
  end,
}
