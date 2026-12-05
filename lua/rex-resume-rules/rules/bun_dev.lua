return {
  name = "bun_dev",
  category = "dev",
  mode = "detect",
  programs = { "bun" },
  requires_dir = true,
  summary = "Resumes `bun run dev` inside trusted project directories (override `script` for other scripts)",
  security_notes = "Requires `dir` so package scripts only auto-resume inside trusted project trees.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "bun_dev requires `dir` (set global `dir` or `overrides.bun_dev.dir`)"
    end
    local script = (ctx.opts and ctx.opts.script) or "dev"
    return {
      command = { "bun", "run", script },
      dir = target_dir,
      detect = true,
    }
  end,
}
