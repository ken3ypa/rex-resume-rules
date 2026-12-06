return {
  name = "lnav",
  category = "monitoring",
  mode = "detect",
  programs = { "lnav" },
  requires_dir = true,
  summary = "Log file navigator restricted to files under a trusted directory (omits -c and -f)",
  security_notes = "Requires a single string `dir` with rex.match.under(dir) and omits -c (command execution) and -f (script file) flags.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "lnav requires a single string `dir` (set global `dir` or `overrides.lnav.dir`)"
    end
    return {
      command = { "lnav", ctx.match.under(target_dir) },
      detect = true,
      flags = {
        ["-r"] = "keep",
        ["-t"] = "keep",
        ["-q"] = "keep",
      },
    }
  end,
}
