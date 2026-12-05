return {
  name = "ssh",
  category = "remote",
  mode = "detect",
  programs = { "ssh" },
  requires_dir = false,
  summary = "Interactive SSH sessions (supports strict `hosts = { ... }` allowlist; omits -o / ProxyCommand)",
  security_notes = "Omits -o, -F, and remote command arguments to prevent ProxyCommand/arbitrary execution. Set `overrides.ssh.hosts = { 'devbox' }` to restrict hosts.",
  build = function(ctx)
    local target = (ctx.opts and ctx.opts.hosts) or ctx.match.any
    local rule = {
      command = { "ssh", target },
      detect = true,
      flags = {
        ["-4"] = "keep",
        ["-6"] = "keep",
        ["-A"] = "keep",
        ["-D"] = { "keep", values = 1 },
        ["-i"] = { "keep", values = 1 },
        ["-J"] = { "keep", values = 1 },
        ["-L"] = { "keep", values = 1 },
        ["-l"] = { "keep", values = 1 },
        ["-N"] = "keep",
        ["-p"] = { "keep", values = 1 },
        ["-R"] = { "keep", values = 1 },
        ["-T"] = "keep",
        ["-t"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
