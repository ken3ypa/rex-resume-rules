return {
  name = "pnpm_dev",
  category = "dev",
  mode = "detect",
  programs = { "pnpm" },
  requires_dir = true,
  summary = "Resumes `pnpm run dev` inside trusted project directories (override `script` for other scripts)",
  security_notes = "Requires `dir` so package scripts only auto-resume inside trusted project trees.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "pnpm_dev requires `dir` (set global `dir` or `overrides.pnpm_dev.dir`)"
    end
    local script = (ctx.opts and ctx.opts.script) or "dev"
    return {
      command = { "pnpm", "run", script },
      dir = target_dir,
      detect = true,
    }
  end,
}
