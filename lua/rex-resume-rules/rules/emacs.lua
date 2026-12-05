return {
  name = "emacs",
  category = "editors",
  mode = "detect",
  programs = { "emacs", "emacsclient" },
  requires_dir = true,
  summary = "Terminal Emacs under a trusted directory (omits --eval, -l, --load, --batch)",
  security_notes = "Requires `dir` (single path) and restricts files via rex.match.under(dir). Omits Elisp evaluation flags.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if type(target_dir) ~= "string" or target_dir == "" then
      return nil, "emacs requires a single string `dir` (set global `dir` or `overrides.emacs.dir`)"
    end
    local cmd = (ctx.opts and ctx.opts.bare) and { "emacs" } or { "emacs", ctx.match.under(target_dir) }
    local rule = {
      command = cmd,
      detect = true,
      flags = {
        ["-nw"] = "keep",
        ["--no-window-system"] = "keep",
        ["-q"] = "keep",
        ["-Q"] = "keep",
      },
    }
    if ctx.opts and ctx.opts.bare then
      rule.dir = target_dir
    end
    return rule
  end,
}
