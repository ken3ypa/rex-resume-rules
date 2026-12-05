local catalog = require("rex-resume-rules.catalog")
local render = require("rex-resume-rules.render")

local M = {}

local TERMINAL = "com.superlogical.terminal"

local UNTRUSTED_REASONS = {
  no_rule = "No resume.trust rule matches this command (or path is outside rex.match.under).",
  program_differs = "Reported command does not match the running process (wrappers cannot report for another program).",
  wrapped = "Process runs under another non-shell program (such as a sandbox or sudo).",
  flag_not_listed = "Process was started with a flag not listed in the rule's `flags` table.",
  flag_value = "A flag's argument count does not match its `values` spec in the rule.",
  word_excepted = "Command started with a subcommand listed in the rule's `except` list.",
  flags_differ = "Command has extra flags not allowed by the rule or dropped since saving.",
  extra_argument = "Detected command has an extra positional argument not matched by the rule.",
  dir_not_allowed = "Working directory is outside the rule's allowed `dir`.",
  launch_unreadable = "Rex could not read the process command line from the OS.",
  config_incomplete = "init.lua had an error before loading completed.",
}

local function normalize_pwd(raw)
  if type(raw) ~= "string" or raw == "" then
    return nil
  end
  -- Strip file://hostname prefix if present
  local path = raw:match("^file://[^/]*(/.*)$")
  if path then
    path = path:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
    return path
  end
  return raw
end

local function copy_to_clipboard(text)
  local candidates = {
    { "pbcopy" },
    { "wl-copy" },
    { "xclip", "-selection", "clipboard" },
    { "xsel", "--clipboard", "--input" },
  }
  for i = 1, #candidates do
    local res, err = rex.exec(candidates[i], { stdin = text, stdout = false, stderr = false, timeout = 3 })
    if res and res.ok and not err then
      return true, candidates[i][1]
    end
  end
  return false, nil
end

local function deliver_snippet(title, snippet)
  local copied, tool = copy_to_clipboard(snippet)
  if copied then
    local next_step = rex.ui.pick({
      title = title .. " (copied via " .. tool .. ")",
      placeholder = "Press Enter or Escape to close",
      items = {
        { id = "ok", title = "Copied to clipboard", subtitle = snippet:gsub("%s+", " "), icon = "code" },
        { id = "view", title = "View / edit in input box", subtitle = "Useful if clipboard did not transfer", icon = "document" },
      },
    })
    if next_step ~= "view" then
      return
    end
  end
  rex.ui.input({
    title = copied and (title .. " (single-line view)") or (title .. " (clipboard unavailable; copy manually)"),
    value = snippet:gsub("%s+", " "),
    confirm = "Done",
  })
end

local function inspect_pane(get_state)
  local proc, proc_err = rex.block.call(TERMINAL, "process", {})
  local rec_res, _ = rex.block.call(TERMINAL, "program_resume_records", {})
  local pwd_res, _ = rex.block.call(TERMINAL, "pwd", {})

  local fg = type(proc) == "table" and proc.foreground or nil
  local records = (type(rec_res) == "table" and type(rec_res.records) == "table") and rec_res.records or {}

  local cwd = nil
  if type(fg) == "table" and type(fg.cwd) == "string" and fg.cwd ~= "" then
    cwd = fg.cwd
  elseif type(proc) == "table" and type(proc.child) == "table" and type(proc.child.cwd) == "string" and proc.child.cwd ~= "" then
    cwd = proc.child.cwd
  elseif type(pwd_res) == "table" then
    cwd = normalize_pwd(pwd_res.pwd or pwd_res.path)
  elseif type(pwd_res) == "string" then
    cwd = normalize_pwd(pwd_res)
  end

  local state = get_state()

  local items = {}

  if proc_err or not fg then
    items[#items + 1] = {
      id = "no_fg",
      title = "No foreground program detected",
      subtitle = proc_err and tostring(proc_err) or "Only the shell appears active in this pane.",
      icon = "terminal",
    }
  else
    local prog_display = fg.argv0 or fg.name or "(unknown)"
    local fg_detail = "name=" .. tostring(fg.name or "?")
    if fg.pid then
      fg_detail = fg_detail .. " pid=" .. tostring(fg.pid)
    end
    items[#items + 1] = {
      id = "info_fg",
      title = "Foreground: " .. tostring(prog_display),
      subtitle = (cwd or "(unknown cwd)") .. "  |  " .. fg_detail,
      icon = "terminal",
      detail = "process",
    }
  end

  if #records == 0 then
    items[#items + 1] = {
      id = "info_no_records",
      title = "Resume status: no matching record",
      subtitle = "Program neither reported OSC 7577 nor matched any `detect = true` rule.",
      icon = "gear",
      detail = "untracked",
    }
  else
    for i = 1, #records do
      local r = records[i]
      local trusted = r.trusted == true
      local reason = r.untrusted_reason
      local subtitle
      if trusted then
        subtitle = "Matched rule `" .. tostring(r.rule or "?") .. "` (" .. tostring(r.source or "report") .. ")"
      else
        local explain = UNTRUSTED_REASONS[reason] or ("Untrusted: " .. tostring(reason or "unknown"))
        subtitle = tostring(reason or "untrusted") .. " — " .. explain
      end
      items[#items + 1] = {
        id = "rec_" .. i,
        title = (trusted and "Trusted: " or "Blocked: ") .. tostring(r.program or "(program)"),
        subtitle = subtitle,
        icon = trusted and "star" or "gear",
        detail = trusted and "trusted" or tostring(reason or "blocked"),
      }
    end
  end

  -- Check if catalog has matching presets for this foreground program
  local preset_snippets = {}
  if fg then
    local candidates = catalog.find_by_program(fg.argv0 or "")
    if #candidates == 0 and fg.name then
      candidates = catalog.find_by_program(fg.name)
    end
    for i = 1, #candidates do
      local def = candidates[i]
      local is_enabled = state.enabled[def.name] == true
      local action_id = "preset:" .. def.name
      preset_snippets[action_id] = def
      items[#items + 1] = {
        id = action_id,
        title = (is_enabled and "Preset enabled: " or "Copy preset snippet: ") .. def.name,
        subtitle = def.summary,
        icon = "package",
        detail = is_enabled and "enabled" or def.category,
      }
    end
  end

  -- Offer draft rule generation from live foreground process (plus reported argv if present)
  local draft_name, draft_rule, draft_warnings
  if fg then
    local fg_with_argv = {
      argv0 = fg.argv0,
      name = fg.name,
      pid = fg.pid,
      argv = fg.argv,
    }
    if (not fg_with_argv.argv or #fg_with_argv.argv == 0) and #records > 0 then
      for i = 1, #records do
        local r = records[i]
        if type(r.command) == "table" and #r.command > 0 then
          if not r.owner or not fg.pid or r.owner.pid == fg.pid then
            fg_with_argv.argv = r.command
            break
          end
        end
      end
    end
    draft_name, draft_rule, draft_warnings = render.draft_from_process(fg_with_argv, cwd)
    items[#items + 1] = {
      id = "generate_draft",
      title = "Generate & copy draft rule: resume.trust." .. draft_name,
      subtitle = draft_warnings[1] or "Creates a conservative detect = true rule from the current process.",
      icon = "code",
      detail = "draft",
    }
  end

  if #state.skipped > 0 then
    for i = 1, #state.skipped do
      local s = state.skipped[i]
      items[#items + 1] = {
        id = "skipped_" .. i,
        title = "Skipped rule in setup(): " .. s.name,
        subtitle = s.reason,
        icon = "gear",
        detail = "skipped",
      }
    end
  end

  local choice = rex.ui.pick({
    title = "Resume Rules: Inspect Focused Pane",
    placeholder = "Select an item to copy a rule snippet",
    items = items,
  })
  if not choice then
    return
  end

  if choice == "generate_draft" and draft_name and draft_rule then
    local snippet = render.render_set(draft_name, draft_rule)
    deliver_snippet("Draft rule: " .. draft_name, snippet)
  elseif preset_snippets[choice] then
    local def = preset_snippets[choice]
    local dir_hint = cwd or state.dir or "~/code"
    local rule, err = def.build({
      dir = type(dir_hint) == "string" and dir_hint or "~/code",
      opts = {},
      match = render.symbolic_match,
    })
    if rule then
      local snippet = render.render_set(def.name, rule)
      deliver_snippet("Preset rule: " .. def.name, snippet)
    else
      deliver_snippet("Preset note: " .. def.name, tostring(err))
    end
  end
end

local function browse_catalog(get_state)
  local state = get_state()
  local all = catalog.list()
  local items = {}

  for i = 1, #all do
    local def = all[i]
    local badge = state.enabled[def.name] and "enabled" or (def.category .. " · " .. def.mode)
    items[#items + 1] = {
      id = def.name,
      title = def.name,
      subtitle = def.summary,
      icon = def.mode == "osc7577" and "star" or "package",
      detail = badge,
    }
  end

  local picked = rex.ui.pick({
    title = "Resume Rules: Catalog (" .. tostring(#all) .. " rules)",
    placeholder = "Filter by tool name or category...",
    items = items,
  })
  if not picked then
    return
  end

  local def = catalog.get(picked)
  if not def then
    return
  end

  local dir_hint = (type(state.dir) == "string" and state.dir) or "~/code"
  local rule, err = def.build({
    dir = dir_hint,
    opts = {},
    match = render.symbolic_match,
  })
  if not rule then
    deliver_snippet("Rule " .. def.name, tostring(err))
    return
  end

  local snippet = render.render_set(def.name, rule)
  local action = rex.ui.pick({
    title = "Rule: " .. def.name .. " (" .. def.mode .. ")",
    placeholder = "Choose how to copy this rule",
    items = {
      {
        id = "copy_rex_set",
        title = "Copy standalone rex.set(...) snippet",
        subtitle = def.security_notes,
        icon = "code",
      },
      {
        id = "copy_enable",
        title = "Copy setup() entry: " .. string.format("%q", def.name),
        subtitle = "Add this to `enable = { ... }` in require('rex-resume-rules').setup()",
        icon = "document",
      },
    },
  })

  if action == "copy_rex_set" then
    deliver_snippet("Rule: " .. def.name, snippet)
  elseif action == "copy_enable" then
    deliver_snippet("Enable: " .. def.name, string.format("%q,", def.name))
  end
end

---Register Command Palette actions on the Rex server.
---@param get_state fun(): table
function M.register_actions(get_state)
  rex.action({
    name = "resume_rules_inspect",
    title = "Resume Rules: Inspect Focused Pane",
    category = "Resume Rules",
    description = "Inspect why the focused pane's program is trusted or blocked for Program Resume and generate a draft rule",
    keywords = "resume trust osc7577 inspect untrusted rule",
    run = function()
      inspect_pane(get_state)
    end,
  })

  rex.action({
    name = "resume_rules_catalog",
    title = "Resume Rules: Browse Catalog…",
    category = "Resume Rules",
    description = "Browse all curated resume.trust rules and copy ready-to-use Lua snippets",
    keywords = "resume trust catalog rules osc7577 presets",
    run = function()
      browse_catalog(get_state)
    end,
  })
end

M.UNTRUSTED_REASONS = UNTRUSTED_REASONS

return M
