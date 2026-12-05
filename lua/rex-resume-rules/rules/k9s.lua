return {
  name = "k9s",
  category = "tui",
  mode = "detect",
  programs = { "k9s" },
  requires_dir = false,
  summary = "Kubernetes TUI (preserves context, namespace, readonly mode, and KUBECONFIG)",
  security_notes = "Keeps context/namespace/readonly selectors and KUBECONFIG; omits arbitrary plugin/script paths.",
  build = function(ctx)
    local rule = {
      command = { "k9s" },
      detect = true,
      env = {
        KUBECONFIG = "keep",
      },
      flags = {
        ["-A"] = "keep",
        ["--all-namespaces"] = "keep",
        ["-c"] = { "keep", values = 1 },
        ["--command"] = { "keep", values = 1 },
        ["--context"] = { "keep", values = 1 },
        ["--headless"] = "keep",
        ["--kubeconfig"] = { "keep", values = 1 },
        ["-n"] = { "keep", values = 1 },
        ["--namespace"] = { "keep", values = 1 },
        ["--readonly"] = "keep",
        ["--refresh"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
