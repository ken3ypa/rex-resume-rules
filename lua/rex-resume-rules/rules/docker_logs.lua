return {
  name = "docker_logs",
  category = "monitoring",
  mode = "detect",
  programs = { "docker" },
  requires_dir = false,
  summary = "Stream container logs (docker logs -f <container>)",
  security_notes = "Matches only the read-only `docker logs` subcommand; never matches `docker run` or `docker exec`.",
  build = function(ctx)
    local target = (ctx.opts and ctx.opts.containers) or ctx.match.any
    local rule = {
      command = { "docker", "logs", target },
      detect = true,
      env = {
        DOCKER_CONTEXT = "keep",
        DOCKER_HOST = "keep",
      },
      flags = {
        ["-f"] = "keep",
        ["--follow"] = "keep",
        ["--since"] = { "keep", values = 1 },
        ["--tail"] = { "keep", values = 1 },
        ["-n"] = { "keep", values = 1 },
        ["-t"] = "keep",
        ["--timestamps"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
