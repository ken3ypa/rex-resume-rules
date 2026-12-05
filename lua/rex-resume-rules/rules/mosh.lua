return {
  name = "mosh",
  category = "remote",
  mode = "detect",
  programs = { "mosh", "mosh-client" },
  requires_dir = false,
  summary = "Interactive Mosh sessions (supports `hosts = { ... }` allowlist; omits --ssh arbitrary command)",
  security_notes = "Omits --ssh and --server to avoid arbitrary command execution on resume.",
  build = function(ctx)
    local target = (ctx.opts and ctx.opts.hosts) or ctx.match.any
    local rule = {
      command = { "mosh", target },
      detect = true,
      flags = {
        ["-4"] = "keep",
        ["-6"] = "keep",
        ["-p"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["--predict"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
