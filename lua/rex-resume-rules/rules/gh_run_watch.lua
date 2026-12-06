return {
  name = "gh_run_watch",
  category = "monitoring",
  mode = "detect",
  programs = { "gh" },
  requires_dir = false,
  summary = "Watch an active GitHub Actions workflow run (gh run watch)",
  security_notes = "Matches only the read-only `gh run watch` subcommand; never matches gh api, pr merge, or workflow run.",
  build = function(ctx)
    local rule = {
      command = { "gh", "run", "watch" },
      detect = true,
      flags = {
        ["-i"] = { "keep", values = 1 },
        ["--interval"] = { "keep", values = 1 },
        ["--compact"] = "keep",
        ["--exit-status"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
