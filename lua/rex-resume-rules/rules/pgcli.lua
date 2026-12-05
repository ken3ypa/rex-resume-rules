return {
  name = "pgcli",
  category = "db",
  mode = "detect",
  programs = { "pgcli" },
  requires_dir = false,
  summary = "PostgreSQL CLI with autocomplete (preserves connection flags & PG* env; omits PGPASSWORD)",
  security_notes = "Keeps connection parameters only; omits --pgclirc and PGPASSWORD.",
  build = function(ctx)
    local rule = {
      command = { "pgcli" },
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
