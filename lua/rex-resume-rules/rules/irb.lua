return {
  name = "irb",
  category = "repl",
  mode = "detect",
  programs = { "irb" },
  requires_dir = true,
  summary = "Interactive Ruby shell inside trusted directories (omits -e, -r, -I)",
  security_notes = "Requires `dir` and omits code-loading flags (-e, -r, -I).",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "irb requires `dir` (set global `dir` or `overrides.irb.dir`)"
    end
    return {
      command = { "irb" },
      dir = target_dir,
      detect = true,
      flags = {
        ["--noautocomplete"] = "keep",
        ["--nomultiline"] = "keep",
        ["--simple-prompt"] = "keep",
      },
    }
  end,
}
