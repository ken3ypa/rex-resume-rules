return {
  name = "tail_log",
  category = "monitoring",
  mode = "detect",
  programs = { "tail" },
  requires_dir = true,
  summary = "Follow log files under a trusted directory (tail -f / -F)",
  security_notes = "Requires `dir` and restricts target paths with rex.match.under(dir).",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "tail_log requires a single string `dir` (set global `dir` or `overrides.tail_log.dir`)"
    end
    return {
      command = { "tail", ctx.match.under(target_dir) },
      detect = true,
      flags = {
        ["-f"] = "keep",
        ["-F"] = "keep",
        ["-n"] = { "keep", values = 1 },
      },
    }
  end,
}
