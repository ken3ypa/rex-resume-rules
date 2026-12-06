return {
  name = "wrangler_dev",
  category = "dev",
  mode = "detect",
  programs = { "wrangler" },
  requires_dir = true,
  summary = "Cloudflare Workers local dev server (`wrangler dev`) inside a trusted directory",
  security_notes = "Requires `dir`, matches only `wrangler dev`, and omits custom --config / secret flags.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "wrangler_dev requires `dir` (set global `dir` or `overrides.wrangler_dev.dir`)"
    end
    return {
      command = { "wrangler", "dev" },
      dir = target_dir,
      detect = true,
      flags = {
        ["--port"] = { "keep", values = 1 },
        ["--ip"] = { "keep", values = 1 },
        ["--local"] = "keep",
        ["--remote"] = "keep",
        ["--env"] = { "keep", values = 1 },
        ["--live-reload"] = "keep",
        ["--inspector-port"] = { "keep", values = 1 },
      },
    }
  end,
}
