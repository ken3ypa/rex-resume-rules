return {
  name = "htop",
  category = "monitoring",
  mode = "detect",
  programs = { "htop" },
  requires_dir = false,
  summary = "Interactive process viewer",
  security_notes = "Read-only monitoring flags only (delay, tree, filter, sort, user).",
  build = function(ctx)
    local rule = {
      command = { "htop" },
      detect = true,
      flags = {
        ["-d"] = { "keep", values = 1 },
        ["--delay"] = { "keep", values = 1 },
        ["-F"] = { "keep", values = 1 },
        ["--filter"] = { "keep", values = 1 },
        ["-s"] = { "keep", values = 1 },
        ["--sort-key"] = { "keep", values = 1 },
        ["-t"] = "keep",
        ["--tree"] = "keep",
        ["-u"] = { "keep", values = 1 },
        ["--user"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
