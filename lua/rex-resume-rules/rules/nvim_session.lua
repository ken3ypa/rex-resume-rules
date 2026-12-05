return {
  name = "nvim_session",
  category = "editors",
  mode = "osc7577",
  programs = { "nvim" },
  requires_dir = false,
  summary = "Neovim OSC 7577 session restore (`nvim -S` restricted to a dedicated sessions directory)",
  security_notes = "Pairs with OSC 7577 reporters (e.g. nvim-osc7577). Restricts `-S` script loading strictly to `session_dir` (default `~/.local/state/nvim/sessions`).",
  build = function(ctx)
    local session_dir = (ctx.opts and ctx.opts.session_dir) or "~/.local/state/nvim/sessions"
    if type(session_dir) ~= "string" or session_dir == "" then
      return nil, "nvim_session requires a string `session_dir`"
    end
    local rule = {
      command = { "nvim", "-S", ctx.match.under(session_dir) },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
