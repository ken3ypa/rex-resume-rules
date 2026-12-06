return {
  name = "vite",
  category = "dev",
  mode = "detect",
  programs = { "vite" },
  requires_dir = true,
  summary = "Vite dev server inside a trusted project directory (keeps port/host/mode flags)",
  security_notes = "Requires `dir` and omits --config so arbitrary config files cannot be injected on resume.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "vite requires `dir` (set global `dir` or `overrides.vite.dir`)"
    end
    return {
      command = { "vite" },
      dir = target_dir,
      detect = true,
      flags = {
        ["--port"] = { "keep", values = 1 },
        ["-p"] = { "keep", values = 1 },
        ["--host"] = { "keep", values = "optional" },
        ["--strictPort"] = "keep",
        ["--open"] = { "keep", values = "optional" },
        ["-m"] = { "keep", values = 1 },
        ["--mode"] = { "keep", values = 1 },
      },
    }
  end,
}
