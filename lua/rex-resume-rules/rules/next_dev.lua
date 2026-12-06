return {
  name = "next_dev",
  category = "dev",
  mode = "detect",
  programs = { "next" },
  requires_dir = true,
  summary = "Next.js dev server (`next dev`) inside a trusted directory (keeps port, host, and Turbopack flags)",
  security_notes = "Requires `dir` and matches only the `dev` subcommand.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "next_dev requires `dir` (set global `dir` or `overrides.next_dev.dir`)"
    end
    return {
      command = { "next", "dev" },
      dir = target_dir,
      detect = true,
      flags = {
        ["-p"] = { "keep", values = 1 },
        ["--port"] = { "keep", values = 1 },
        ["-H"] = { "keep", values = 1 },
        ["--hostname"] = { "keep", values = 1 },
        ["--turbopack"] = "keep",
        ["--turbo"] = "keep",
      },
    }
  end,
}
