return {
  name = "stern",
  category = "monitoring",
  mode = "detect",
  programs = { "stern" },
  requires_dir = false,
  summary = "Multi-pod Kubernetes log tailing (keeps namespace, context, container, and tail flags)",
  security_notes = "Read-only log streaming; preserves KUBECONFIG and omits custom template/config file flags.",
  build = function(ctx)
    local query = (ctx.opts and ctx.opts.queries) or ctx.match.any
    local rule = {
      command = { "stern", query },
      detect = true,
      env = {
        KUBECONFIG = "keep",
      },
      flags = {
        ["-n"] = { "keep", values = 1 },
        ["--namespace"] = { "keep", values = 1 },
        ["-A"] = "keep",
        ["--all-namespaces"] = "keep",
        ["--context"] = { "keep", values = 1 },
        ["--container"] = { "keep", values = 1 },
        ["--tail"] = { "keep", values = 1 },
        ["-s"] = { "keep", values = 1 },
        ["--since"] = { "keep", values = 1 },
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
