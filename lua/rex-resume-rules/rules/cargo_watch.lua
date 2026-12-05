return {
  name = "cargo_watch",
  category = "dev",
  mode = "detect",
  programs = { "cargo", "cargo-watch" },
  requires_dir = true,
  summary = "Resumes `cargo watch` inside trusted project directories (omits -s / -x arbitrary shell commands by default)",
  security_notes = "Requires `dir`. Deliberately omits -s/--shell and -x/--exec; opt in via `overrides.cargo_watch.flags` if needed.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "cargo_watch requires `dir` (set global `dir` or `overrides.cargo_watch.dir`)"
    end
    return {
      command = { "cargo", "watch" },
      dir = target_dir,
      detect = true,
      flags = {
        ["-c"] = "keep",
        ["--clear"] = "keep",
        ["-d"] = { "keep", values = 1 },
        ["--delay"] = { "keep", values = 1 },
        ["-q"] = "keep",
        ["--quiet"] = "keep",
        ["-w"] = { "keep", values = 1 },
        ["--watch"] = { "keep", values = 1 },
      },
    }
  end,
}
