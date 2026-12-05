return {
  name = "helix",
  category = "editors",
  mode = "detect",
  programs = { "hx", "helix" },
  requires_dir = true,
  summary = "Helix editor under a trusted directory (set `overrides.helix.binary = 'helix'` on distros using `helix`)",
  security_notes = "Requires `dir` (single path) and restricts file arguments via rex.match.under(dir). Omits --config.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "helix requires a single string `dir` (set global `dir` or `overrides.helix.dir`)"
    end
    local bin = (ctx.opts and ctx.opts.binary) or "hx"
    local cmd = (ctx.opts and ctx.opts.bare) and { bin } or { bin, ctx.match.under(target_dir) }
    local rule = {
      command = cmd,
      detect = true,
      flags = {
        ["-v"] = "keep",
        ["--vsplit"] = "keep",
        ["--hsplit"] = "keep",
      },
    }
    if ctx.opts and ctx.opts.bare then
      rule.dir = target_dir
    end
    return rule
  end,
}
