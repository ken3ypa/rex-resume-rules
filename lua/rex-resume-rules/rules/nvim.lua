return {
  name = "nvim",
  category = "editors",
  mode = "detect",
  programs = { "nvim" },
  requires_dir = true,
  summary = "Neovim editing a file under a trusted directory (omits -c, --cmd, -S, -u, -l)",
  security_notes = "Requires `dir` (single path) and restricts file arguments via rex.match.under(dir). Omits script/command execution flags (-c, --cmd, -S, -u, -l).",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "nvim requires a single string `dir` (set global `dir` or `overrides.nvim.dir`)"
    end
    local cmd = (ctx.opts and ctx.opts.bare) and { "nvim" } or { "nvim", ctx.match.under(target_dir) }
    local rule = {
      command = cmd,
      detect = true,
      flags = {
        ["-O"] = "keep",
        ["-o"] = "keep",
        ["-p"] = "keep",
        ["-R"] = "keep",
        ["--clean"] = "keep",
      },
    }
    if ctx.opts and ctx.opts.bare then
      rule.dir = target_dir
    end
    return rule
  end,
}
