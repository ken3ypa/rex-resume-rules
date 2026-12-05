return {
  name = "gh_dash",
  category = "tui",
  mode = "detect",
  programs = { "gh", "gh-dash" },
  requires_dir = false,
  summary = "GitHub CLI dashboard TUI (`gh dash`)",
  security_notes = "Matches only the `gh dash` subcommand; omits --config to avoid loading untrusted config files.",
  build = function(ctx)
    local rule = {
      command = { "gh", "dash" },
      detect = true,
      flags = {
        ["--debug"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
