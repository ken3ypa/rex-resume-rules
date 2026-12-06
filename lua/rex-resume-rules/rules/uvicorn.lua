return {
  name = "uvicorn",
  category = "dev",
  mode = "detect",
  programs = { "uvicorn" },
  requires_dir = true,
  summary = "Python ASGI dev server (`uvicorn <app> --reload`) inside a trusted directory",
  security_notes = "Requires `dir` and omits --env-file and arbitrary SSL/factory flags.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "uvicorn requires `dir` (set global `dir` or `overrides.uvicorn.dir`)"
    end
    local app_target = (ctx.opts and ctx.opts.app) or ctx.match.any
    return {
      command = { "uvicorn", app_target },
      dir = target_dir,
      detect = true,
      flags = {
        ["--reload"] = "keep",
        ["--host"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["--log-level"] = { "keep", values = 1 },
        ["--workers"] = { "keep", values = 1 },
      },
    }
  end,
}
