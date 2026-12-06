return {
  name = "kubectl_logs",
  category = "monitoring",
  mode = "detect",
  programs = { "kubectl" },
  requires_dir = false,
  summary = "Stream Kubernetes pod logs (kubectl logs -f <target>)",
  security_notes = "Matches only the read-only `kubectl logs` subcommand; never matches exec, apply, or delete.",
  build = function(ctx)
    local target = (ctx.opts and ctx.opts.targets) or ctx.match.any
    local rule = {
      command = { "kubectl", "logs", target },
      detect = true,
      env = {
        KUBECONFIG = "keep",
      },
      flags = {
        ["-f"] = "keep",
        ["--follow"] = "keep",
        ["-n"] = { "keep", values = 1 },
        ["--namespace"] = { "keep", values = 1 },
        ["--context"] = { "keep", values = 1 },
        ["--container"] = { "keep", values = 1 },
        ["--tail"] = { "keep", values = 1 },
        ["--since"] = { "keep", values = 1 },
        ["--timestamps"] = "keep",
        ["-p"] = "keep",
        ["--previous"] = "keep",
        ["--all-containers"] = "keep",
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
