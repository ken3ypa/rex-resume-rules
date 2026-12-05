return {
  name = "rails_server",
  category = "dev",
  mode = "detect",
  programs = { "rails", "ruby" },
  requires_dir = true,
  summary = "Resumes `rails server` inside trusted project directories",
  security_notes = "Requires `dir`. Keeps only port, binding, and environment flags.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "rails_server requires `dir` (set global `dir` or `overrides.rails_server.dir`)"
    end
    return {
      command = { "rails", "server" },
      dir = target_dir,
      detect = true,
      flags = {
        ["-b"] = { "keep", values = 1 },
        ["--binding"] = { "keep", values = 1 },
        ["-e"] = { "keep", values = 1 },
        ["--environment"] = { "keep", values = 1 },
        ["-p"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
      },
    }
  end,
}
