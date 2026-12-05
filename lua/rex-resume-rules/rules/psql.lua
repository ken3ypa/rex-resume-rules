return {
  name = "psql",
  category = "db",
  mode = "detect",
  programs = { "psql" },
  requires_dir = false,
  summary = "Interactive PostgreSQL client (preserves connection flags & PG* env; omits -c and -f)",
  security_notes = "Omits -c/--command and -f/--file so restarting never re-executes SQL statements. Does not preserve PGPASSWORD.",
  build = function(ctx)
    local rule = {
      command = { "psql" },
      detect = true,
      env = {
        PGDATABASE = "keep",
        PGHOST = "keep",
        PGPORT = "keep",
        PGSERVICE = "keep",
        PGUSER = "keep",
      },
      flags = {
        ["-d"] = { "keep", values = 1 },
        ["--dbname"] = { "keep", values = 1 },
        ["-h"] = { "keep", values = 1 },
        ["--host"] = { "keep", values = 1 },
        ["-p"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["-U"] = { "keep", values = 1 },
        ["--username"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
