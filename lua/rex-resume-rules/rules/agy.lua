return {
  name = "agy",
  category = "agents",
  mode = "osc7577",
  programs = { "agy" },
  requires_dir = false,
  summary = "Antigravity CLI (`agy`) OSC 7577 session restore (refuses non-interactive --print/-p/--prompt)",
  security_notes = "Drops one-shot resume/continue flags and refuses non-interactive print/prompt modes on restart.",
  build = function(ctx)
    local rule = {
      command = { "agy", { "--resume", "--conversation", "-r" }, ctx.match.uuid },
      except = {
        "acp", "agent", "agents", "changelog", "conversations", "help",
        "install", "mcp", "mic-serve", "models", "plugin", "plugins",
        "remote-control", "update", "usage",
      },
      flags = {
        ["--add-dir"] = { "keep", values = "many" },
        ["--agent"] = { "keep", values = 1 },
        ["--continue"] = "drop",
        ["-c"] = "drop",
        ["--conversation"] = { "drop", values = 1 },
        ["--dangerously-skip-permissions"] = "keep",
        ["--effort"] = { "keep", values = 1 },
        ["-i"] = { "drop", values = 1 },
        ["--mode"] = { "keep", values = 1 },
        ["--model"] = { "keep", values = 1 },
        ["--new-project"] = "drop",
        ["-p"] = "refuse",
        ["--print"] = "refuse",
        ["--project"] = { "keep", values = 1 },
        ["--prompt"] = "refuse",
        ["--prompt-interactive"] = { "drop", values = 1 },
        ["-r"] = { "drop", values = 1 },
        ["--remote-agent"] = "keep",
        ["--remote-control"] = "keep",
        ["--resume"] = { "drop", values = 1 },
        ["--sandbox"] = "keep",
        ["--settings"] = { "keep", values = 1 },
      },
    }
    if ctx.dir then
      rule.dir = ctx.dir
    end
    return rule
  end,
}
