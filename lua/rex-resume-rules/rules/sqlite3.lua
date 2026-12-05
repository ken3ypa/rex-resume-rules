return {
  name = "sqlite3",
  category = "db",
  mode = "detect",
  programs = { "sqlite3" },
  requires_dir = true,
  summary = "Interactive SQLite shell for databases under a trusted directory (omits -cmd and -init)",
  security_notes = "Requires `dir` (single path) and restricts database paths via rex.match.under(dir). Omits -cmd and -init.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "sqlite3 requires a single string `dir` (set global `dir` or `overrides.sqlite3.dir`)"
    end
    return {
      command = { "sqlite3", ctx.match.under(target_dir) },
      detect = true,
      flags = {
        ["-box"] = "keep",
        ["-column"] = "keep",
        ["-header"] = "keep",
        ["-readonly"] = "keep",
        ["-table"] = "keep",
      },
    }
  end,
}
