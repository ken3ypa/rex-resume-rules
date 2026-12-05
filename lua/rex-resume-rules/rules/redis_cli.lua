return {
  name = "redis_cli",
  category = "db",
  mode = "detect",
  programs = { "redis-cli" },
  requires_dir = false,
  summary = "Interactive Redis shell (keeps host/port/db/TLS flags; omits passwords and --eval)",
  security_notes = "Omits -a, --pass, --eval, and REDISCLI_AUTH so credentials are not stored and Lua scripts never auto-run.",
  build = function(ctx)
    local rule = {
      command = { "redis-cli" },
      detect = true,
      flags = {
        ["-h"] = { "keep", values = 1 },
        ["-n"] = { "keep", values = 1 },
        ["-p"] = { "keep", values = 1 },
        ["--sni"] = { "keep", values = 1 },
        ["--tls"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
