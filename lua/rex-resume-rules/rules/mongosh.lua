return {
  name = "mongosh",
  category = "db",
  mode = "detect",
  programs = { "mongosh" },
  requires_dir = false,
  summary = "Interactive MongoDB Shell (keeps host/port/user/tls flags; omits --eval, -f, and --password)",
  security_notes = "Omits --eval, -f/--file, and --password so scripts and credentials are never replayed on resume.",
  build = function(ctx)
    local rule = {
      command = { "mongosh" },
      detect = true,
      flags = {
        ["--host"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["-u"] = { "keep", values = 1 },
        ["--username"] = { "keep", values = 1 },
        ["--authenticationDatabase"] = { "keep", values = 1 },
        ["--tls"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
