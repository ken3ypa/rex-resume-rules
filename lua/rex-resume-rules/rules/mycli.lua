return {
  name = "mycli",
  category = "db",
  mode = "detect",
  programs = { "mycli" },
  requires_dir = false,
  summary = "Interactive MySQL/MariaDB client with autocomplete (omits -p, -e, and MYSQL_PWD)",
  security_notes = "Omits -p/--password, -e/--execute, and MYSQL_PWD so credentials and SQL statements are never replayed.",
  build = function(ctx)
    local rule = {
      command = { "mycli" },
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
        ["--ssl"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
