return {
  name = "mysql",
  category = "db",
  mode = "detect",
  programs = { "mysql" },
  requires_dir = false,
  summary = "Interactive MySQL client (keeps host/port/user/database flags; omits -p, -e, and MYSQL_PWD)",
  security_notes = "Omits -p/--password, -e/--execute, --init-command, and MYSQL_PWD so credentials and queries are never replayed.",
  build = function(ctx)
    local rule = {
      command = { "mysql" },
      detect = true,
      flags = {
        ["-h"] = { "keep", values = 1 },
        ["--host"] = { "keep", values = 1 },
        ["-P"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["-u"] = { "keep", values = 1 },
        ["--user"] = { "keep", values = 1 },
        ["-D"] = { "keep", values = 1 },
        ["--database"] = { "keep", values = 1 },
        ["--protocol"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
