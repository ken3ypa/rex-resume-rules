return {
  name = "npm_dev",
  category = "dev",
  mode = "detect",
  programs = { "npm run dev", "npm" },
  requires_dir = true,
  summary = "Resumes `npm run dev` (handles npm's rewritten single-token argv0 via `run`)",
  security_notes = "Requires `dir` so package scripts only auto-resume inside trusted project trees.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "npm_dev requires `dir` (set global `dir` or `overrides.npm_dev.dir`)"
    end
    local script = (ctx.opts and ctx.opts.script) or "dev"
    return {
      command = { "npm run " .. script },
      run = { "npm", "run", script },
      dir = target_dir,
      detect = true,
    }
  end,
}
