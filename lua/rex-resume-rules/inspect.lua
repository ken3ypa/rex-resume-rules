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

local SHELL_NAMES = {
  zsh = true,
  bash = true,
  sh = true,
  fish = true,
  nu = true,
  nushell = true,
  dash = true,
  ksh = true,
  tcsh = true,
  csh = true,
  pwsh = true,
}

local function normalize_pwd(raw)
  if type(raw) ~= "string" or raw == "" then
    return nil
  end
  local path = raw:match("^file://[^/]*(/.*)$")
  if path then
    path = path:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
    return path
  end
  return raw
end

local function is_shell_name(name)
  if type(name) ~= "string" or name == "" then
    return true
  end
  local base = (name:match("([^/\\]+)$") or name):gsub("^%-", ""):lower()
  return SHELL_NAMES[base] == true
end

local function shorten_path(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  local home = os.getenv("HOME")
  if type(home) == "string" and home ~= "" then
    home = home:gsub("/+$", "")
    if path == home then
      return "~"
    end
    if path:sub(1, #home + 1) == home .. "/" then
      return "~" .. path:sub(#home + 1)
    end
  end
  return path
end

---Copy text to system clipboard (sets UTF-8 locale env for macOS `pbcopy` under minimal `launchd`).
---@param text string
---@return boolean ok
---@return string? tool
local function copy_to_clipboard(text)
  local pbcopy_env = {
    LC_ALL = false,
    LC_CTYPE = "UTF-8",
    LANG = "en_US.UTF-8",
  }
  local candidates = {
    { argv = { "/usr/bin/pbcopy" }, env = pbcopy_env, label = "pbcopy" },
    { argv = { "pbcopy" }, env = pbcopy_env, label = "pbcopy" },
    { argv = { "wl-copy" }, label = "wl-copy" },
    { argv = { "xclip", "-selection", "clipboard" }, label = "xclip" },
    { argv = { "xsel", "--clipboard", "--input" }, label = "xsel" },
  }
  for i = 1, #candidates do
    local c = candidates[i]
    local res, err = rex.exec(c.argv, {
      stdin = text,
      env = c.env,
      stdout = false,
      stderr = false,
      timeout = 3,
    })
    if res and res.ok and not err then
      return true, c.label
    end
  end
  return false, nil
end

M.copy_to_clipboard = copy_to_clipboard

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

local function jump_to_pane(session_id, window_id, block_id)
  if not session_id or not block_id or type(rex.call) ~= "function" then
    return false
  end
  local _, err = rex.call("session.focus_block", {
    session_id = session_id,
    block_id = block_id,
  })
  if err then
    return false
  end
  if type(rex.client) == "table" and type(rex.client.queue) == "function" then
    local args = { session_id = session_id }
    if window_id then
      args.window_id = window_id
    end
    pcall(rex.client.queue, "session.select", args)
  end
  return true
end

local function find_matching_presets(fg)
  if type(fg) ~= "table" then
    return {}
  end
  local candidates = catalog.find_by_program(fg.argv0 or "")
  if #candidates == 0 and fg.name then
    candidates = catalog.find_by_program(fg.name)
  end
  return candidates
end

---Scan every terminal pane across all sessions on the active Rex server and classify resume readiness.
---@param ctx? table
---@return table summary
function M.audit_workspace(ctx)
  local summary = {
    total = 0,
    trusted = 0,
    blocked = 0,
    untracked = 0,
    idle = 0,
    panes = {},
  }
  if type(rex.call) ~= "function" then
    return summary
  end

  local slist, serr = rex.call("session.list", {})
  if not slist or serr or type(slist.sessions) ~= "table" then
    return summary
  end

  local status_rank = {
    blocked = 1,
    untracked = 2,
    trusted = 3,
    idle = 4,
  }

  for si = 1, #slist.sessions do
    local sess = slist.sessions[si]
    local sid = sess.session_id
    local s_label = sess.label or sid
    local view = rex.call("session.view", { session_id = sid })
    if type(view) == "table" and type(view.windows) == "table" then
      for wi = 1, #view.windows do
        local win = view.windows[wi]
        local wid = win.window_id
        local w_label = win.label or ("tab " .. tostring(wi))
        if type(win.layers) == "table" then
          for li = 1, #win.layers do
            local layer = win.layers[li]
            if type(layer.blocks) == "table" then
              for bi = 1, #layer.blocks do
                local blk = layer.blocks[bi]
                if blk.creator_name == TERMINAL and blk.block_id then
                  local bid = blk.block_id
                  local proc = rex.call(TERMINAL .. ".process", {
                    session_id = sid,
                    block_id = bid,
                    args = {},
                  })
                  local rec_res = rex.call(TERMINAL .. ".program_resume_records", {
                    session_id = sid,
                    block_id = bid,
                    args = {},
                  })

                  local fg = type(proc) == "table" and proc.foreground or nil
                  local child = type(proc) == "table" and proc.child or nil
                  local records = (type(rec_res) == "table" and type(rec_res.records) == "table") and rec_res.records or {}

                  local cwd = nil
                  if type(fg) == "table" and type(fg.cwd) == "string" and fg.cwd ~= "" then
                    cwd = fg.cwd
                  elseif type(child) == "table" and type(child.cwd) == "string" and child.cwd ~= "" then
                    cwd = child.cwd
                  end

                  local chosen_trusted = nil
                  local first_blocked = nil
                  for ri = 1, #records do
                    local r = records[ri]
                    if r.trusted == true then
                      chosen_trusted = r
                      break
                    elseif not first_blocked then
                      first_blocked = r
                    end
                  end

                  local status = "idle"
                  local reason = nil
                  local matched_rule = nil
                  local program = fg and (fg.argv0 or fg.name) or nil

                  if chosen_trusted then
                    status = "trusted"
                    matched_rule = chosen_trusted.rule
                    program = chosen_trusted.program or program
                  elseif first_blocked then
                    status = "blocked"
                    reason = first_blocked.untrusted_reason or "untrusted"
                    program = first_blocked.program or program
                  elseif fg and not is_shell_name(fg.name or fg.argv0) then
                    status = "untracked"
                  end

                  summary.total = summary.total + 1
                  summary[status] = summary[status] + 1

                  local presets = find_matching_presets(fg)
                  local preset_names = {}
                  for pi = 1, #presets do
                    preset_names[#preset_names + 1] = presets[pi].name
                  end

                  summary.panes[#summary.panes + 1] = {
                    session_id = sid,
                    session_label = s_label,
                    window_id = wid,
                    window_label = w_label,
                    block_id = bid,
                    block_label = blk.label or "",
                    is_current = ctx ~= nil and ctx.session_id == sid and ctx.block_id == bid,
                    status = status,
                    reason = reason,
                    matched_rule = matched_rule,
                    program = program,
                    cwd = cwd,
                    fg = fg,
                    records = records,
                    presets = preset_names,
                    _rank = status_rank[status] or 9,
                  }
                end
              end
            end
          end
        end
      end
    end
  end

  table.sort(summary.panes, function(a, b)
    if a._rank ~= b._rank then
      return a._rank < b._rank
    end
    if a.is_current ~= b.is_current then
      return a.is_current
    end
    local ka = (a.session_label or "") .. "/" .. (a.window_label or "") .. "/" .. (a.program or "")
    local kb = (b.session_label or "") .. "/" .. (b.window_label or "") .. "/" .. (b.program or "")
    return ka < kb
  end)

  return summary
end

---Detect installed CLI tools in PATH matching the rule catalog + currently running Rex pane programs.
---@param ctx? table
---@param state? table
---@return table suggestion
function M.suggest_setup(ctx, state)
  local all = catalog.list()
  local prog_set = {}
  local prog_list = {}

  for i = 1, #all do
    local def = all[i]
    if type(def.programs) == "table" then
      for j = 1, #def.programs do
        local bin = def.programs[j]:match("^(%S+)")
        if bin and bin:match("^[%w_%-%.]+$") and not prog_set[bin] then
          prog_set[bin] = true
          prog_list[#prog_list + 1] = bin
        end
      end
    end
  end
  table.sort(prog_list)

  local found_bins = {}
  if #prog_list > 0 and rex.exec ~= nil then
    local extra_path = "/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.local/share/mise/shims:$HOME/.asdf/shims:$PATH"
    local script = 'PATH="' .. extra_path .. '"; '
      .. 'for c in "$@"; do command -v "$c" >/dev/null 2>&1 && printf "%s\\n" "$c"; done; true'
    local argv = { "/bin/sh", "-c", script, "rex-suggest" }
    for i = 1, #prog_list do
      argv[#argv + 1] = prog_list[i]
    end
    local res = rex.exec(argv, { timeout = 3 })
    if res and res.ok and type(res.stdout) == "string" then
      for line in (res.stdout .. "\n"):gmatch("([^\r\n]+)\r?\n") do
        found_bins[line] = true
      end
    end
  end

  local running_rules = {}
  local audit = M.audit_workspace(ctx)
  for i = 1, #audit.panes do
    local p = audit.panes[i]
    for j = 1, #p.presets do
      running_rules[p.presets[j]] = true
    end
  end

  local recommended = {}
  local by_cat = {}
  local total_by_cat = {}
  for i = 1, #all do
    local def = all[i]
    total_by_cat[def.category] = (total_by_cat[def.category] or 0) + 1
    local detected_via = nil
    if running_rules[def.name] then
      detected_via = "running"
    elseif type(def.programs) == "table" then
      for j = 1, #def.programs do
        local bin = def.programs[j]:match("^(%S+)")
        if bin and found_bins[bin] then
          detected_via = "PATH"
          break
        end
      end
    end
    if detected_via then
      recommended[#recommended + 1] = {
        name = def.name,
        category = def.category,
        via = detected_via,
        requires_dir = def.requires_dir == true,
      }
      by_cat[def.category] = by_cat[def.category] or {}
      by_cat[def.category][#by_cat[def.category] + 1] = def.name
    end
  end

  -- Promote a category to `presets` if at least half of its rules are detected (and >= 2).
  local presets = {}
  local preset_set = {}
  local cat_order = { "tui", "monitoring", "dev", "db", "editors", "remote", "repl", "agents" }
  for i = 1, #cat_order do
    local cat = cat_order[i]
    local hits = by_cat[cat] or {}
    local total = total_by_cat[cat] or 0
    if #hits >= 2 and total > 0 and (#hits * 2 >= total) then
      presets[#presets + 1] = cat
      preset_set[cat] = true
    end
  end

  local enable = {}
  for i = 1, #recommended do
    local r = recommended[i]
    if not preset_set[r.category] then
      enable[#enable + 1] = r.name
    end
  end

  local dir_val = (state and type(state.dir) == "string" and state.dir) or "~/src"

  local function quote_list(list)
    local parts = {}
    for i = 1, #list do
      parts[i] = string.format("%q", list[i])
    end
    return "{ " .. table.concat(parts, ", ") .. " }"
  end

  local lines = {
    'require("rex-resume-rules").setup({',
    "  dir = " .. string.format("%q", dir_val) .. ",",
  }
  if #presets > 0 then
    lines[#lines + 1] = "  presets = " .. quote_list(presets) .. ","
  end
  if #enable > 0 then
    lines[#lines + 1] = "  enable = " .. quote_list(enable) .. ","
  end
  lines[#lines + 1] = "})"

  local amber_lines = {
    "amber.setup({",
    "  plugins = {",
    "    {",
    '      "ken3ypa/rex-resume-rules",',
    "      opts = {",
    "        dir = " .. string.format("%q", dir_val) .. ",",
  }
  if #presets > 0 then
    amber_lines[#amber_lines + 1] = "        presets = " .. quote_list(presets) .. ","
  end
  if #enable > 0 then
    amber_lines[#amber_lines + 1] = "        enable = " .. quote_list(enable) .. ","
  end
  amber_lines[#amber_lines + 1] = "      },"
  amber_lines[#amber_lines + 1] = "    },"
  amber_lines[#amber_lines + 1] = "  },"
  amber_lines[#amber_lines + 1] = "})"

  return {
    dir = dir_val,
    presets = presets,
    enable = enable,
    detected = recommended,
    snippet = table.concat(lines, "\n"),
    amber_snippet = table.concat(amber_lines, "\n"),
  }
end

local function inspect_pane_data(fg, records, cwd, state, extra_opts)
  local items = {}

  if extra_opts and extra_opts.allow_jump then
    items[#items + 1] = {
      id = "__jump__",
      title = "Jump to Rex Pane",
      subtitle = (extra_opts.session_label or "") .. " / " .. (extra_opts.window_label or ""),
      icon = "terminal",
      detail = "Focus",
    }
  end

  if not fg then
    items[#items + 1] = {
      id = "no_fg",
      title = "No foreground program detected",
      subtitle = (extra_opts and extra_opts.proc_err) and tostring(extra_opts.proc_err) or "Only the shell appears active in this pane.",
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

  local preset_snippets = {}
  if fg then
    local candidates = find_matching_presets(fg)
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

  if #state.skipped > 0 and not (extra_opts and extra_opts.allow_back) then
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

  if extra_opts and extra_opts.allow_back then
    items[#items + 1] = {
      id = "__back__",
      title = "← Back to Workspace Audit",
      subtitle = "Or press Escape to go back",
      icon = "server",
      detail = "Esc",
    }
  end

  local title = (extra_opts and extra_opts.title) or "Resume Rules: Inspect Focused Pane"
  local placeholder = (extra_opts and extra_opts.allow_back)
    and "Select an action… (Esc to go back)"
    or "Select an item to copy a rule snippet"

  local choice, why = rex.ui.pick({
    title = title,
    placeholder = placeholder,
    items = items,
  })
  if not choice then
    if extra_opts and extra_opts.allow_back and (why == nil or why == "cancelled") then
      return "back"
    end
    return "done"
  end

  if choice == "__back__" then
    return "back"
  elseif choice == "__jump__" and extra_opts then
    jump_to_pane(extra_opts.session_id, extra_opts.window_id, extra_opts.block_id)
    return "done"
  elseif choice == "generate_draft" and draft_name and draft_rule then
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
  return "done"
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

  inspect_pane_data(fg, records, cwd, get_state(), { proc_err = proc_err })
end

local function run_audit_panes(ctx, get_state, args)
  local include_idle = args and args.include_idle == true
  if args and args.json then
    return M.audit_workspace(ctx)
  end

  while true do
    local summary = M.audit_workspace(ctx)
    local items = {}
    local by_id = {}

    for i = 1, #summary.panes do
      local p = summary.panes[i]
      if include_idle or p.status ~= "idle" then
        local id = "pane:" .. tostring(i)
        by_id[id] = p
        local loc = (p.session_label or "") .. "/" .. (p.window_label or "")
        local prog = p.program or "(shell)"
        local icon = "terminal"
        local detail = p.status:upper()
        local sub_parts = { loc }

        if p.status == "trusted" then
          icon = "star"
          detail = "TRUSTED"
          if p.matched_rule then
            sub_parts[#sub_parts + 1] = "rule: " .. tostring(p.matched_rule)
          end
        elseif p.status == "blocked" then
          icon = "gear"
          detail = "BLOCKED · " .. tostring(p.reason or "untrusted")
          sub_parts[#sub_parts + 1] = UNTRUSTED_REASONS[p.reason] or tostring(p.reason)
        elseif p.status == "untracked" then
          icon = "package"
          detail = #p.presets > 0 and ("PRESET: " .. p.presets[1]) or "UNTRACKED"
          if #p.presets > 0 then
            sub_parts[#sub_parts + 1] = "matching preset: " .. table.concat(p.presets, ", ")
          else
            sub_parts[#sub_parts + 1] = "no rule — select to generate draft"
          end
        else
          icon = "terminal"
          detail = "IDLE"
        end

        if p.cwd then
          sub_parts[#sub_parts + 1] = shorten_path(p.cwd) or p.cwd
        end

        items[#items + 1] = {
          id = id,
          title = (p.is_current and "* " or "") .. prog,
          subtitle = table.concat(sub_parts, " · "),
          icon = icon,
          detail = detail,
        }
      end
    end

    if not include_idle and summary.idle > 0 then
      items[#items + 1] = {
        id = "__toggle_idle__",
        title = string.format("Show %d idle shell pane%s…", summary.idle, summary.idle == 1 and "" or "s"),
        subtitle = "Shell-only panes resume their working directory automatically",
        icon = "terminal",
        detail = "Filter",
      }
    elseif include_idle then
      items[#items + 1] = {
        id = "__toggle_idle__",
        title = "Hide idle shell panes",
        subtitle = "Focus on active programs",
        icon = "terminal",
        detail = "Filter",
      }
    end

    items[#items + 1] = {
      id = "__refresh__",
      title = "Refresh Workspace Audit",
      subtitle = "Rescan all Rex sessions and terminal panes",
      icon = "clock",
      detail = "Rescan",
    }

    local title = string.format(
      "Resume Audit: %d trusted · %d blocked · %d untracked",
      summary.trusted,
      summary.blocked,
      summary.untracked
    )
    local choice = rex.ui.pick({
      title = title,
      placeholder = "Select any pane to jump, inspect untrusted_reason, or copy a rule…",
      items = items,
    })

    if not choice then
      return
    elseif choice == "__toggle_idle__" then
      include_idle = not include_idle
    elseif choice == "__refresh__" then
      -- loop rescans
    else
      local p = by_id[choice]
      if p then
        local nav = inspect_pane_data(p.fg, p.records, p.cwd, get_state(), {
          title = "Pane Audit: " .. (p.program or "(shell)") .. " (" .. p.status .. ")",
          allow_jump = true,
          allow_back = true,
          session_id = p.session_id,
          session_label = p.session_label,
          window_id = p.window_id,
          window_label = p.window_label,
          block_id = p.block_id,
        })
        if nav ~= "back" then
          return
        end
      end
    end
  end
end

local function run_suggest_setup(ctx, get_state, args)
  local suggestion = M.suggest_setup(ctx, get_state())
  if args and args.json then
    return suggestion
  end

  local items = {
    {
      id = "copy_setup",
      title = "Copy recommended require(\"rex-resume-rules\").setup({ ... })",
      subtitle = string.format(
        "%d preset%s · %d extra rule%s (from %d detected tools)",
        #suggestion.presets,
        #suggestion.presets == 1 and "" or "s",
        #suggestion.enable,
        #suggestion.enable == 1 and "" or "s",
        #suggestion.detected
      ),
      icon = "code",
      detail = "init.lua",
    },
    {
      id = "copy_amber",
      title = "Copy recommended Amber plugin spec",
      subtitle = "Ready for amber.setup({ plugins = { ... } })",
      icon = "package",
      detail = "Amber",
    },
  }

  for i = 1, #suggestion.detected do
    local d = suggestion.detected[i]
    items[#items + 1] = {
      id = "det:" .. d.name,
      title = d.name,
      subtitle = "Category: " .. d.category .. (d.requires_dir and " · requires dir" or ""),
      icon = d.via == "running" and "star" or "document",
      detail = d.via,
    }
  end

  local choice = rex.ui.pick({
    title = string.format("Suggest Setup: %d tools detected on this machine", #suggestion.detected),
    placeholder = "Copy the generated setup() block or inspect detected tools…",
    items = items,
  })
  if choice == "copy_setup" then
    deliver_snippet("Recommended rex-resume-rules setup()", suggestion.snippet)
  elseif choice == "copy_amber" then
    deliver_snippet("Recommended Amber spec", suggestion.amber_snippet)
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

  while true do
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
    local action, why = rex.ui.pick({
      title = "Rule: " .. def.name .. " (" .. def.mode .. ")",
      placeholder = "Choose how to copy this rule… (Esc to go back)",
      items = {
        {
          id = "copy_rex_set",
          title = "Copy standalone rex.set(...) snippet",
          subtitle = def.security_notes,
          icon = "code",
          detail = "rex.set",
        },
        {
          id = "copy_enable",
          title = "Copy setup() entry: " .. string.format("%q", def.name),
          subtitle = "Add this to `enable = { ... }` in require('rex-resume-rules').setup()",
          icon = "document",
          detail = "enable",
        },
        {
          id = "__back__",
          title = "← Back to Catalog",
          subtitle = "Or press Escape to go back",
          icon = "package",
          detail = "Esc",
        },
      },
    })

    if not action then
      if why ~= nil and why ~= "cancelled" then
        return
      end
      -- Esc returns to catalog list
    elseif action == "__back__" then
      -- loop returns to catalog list
    elseif action == "copy_rex_set" then
      deliver_snippet("Rule: " .. def.name, snippet)
      return
    elseif action == "copy_enable" then
      deliver_snippet("Enable: " .. def.name, string.format("%q,", def.name))
      return
    end
  end
end

---Register Command Palette actions on the Rex server.
---@param get_state fun(): table
function M.register_actions(get_state)
  rex.action({
    name = "resume_rules_audit",
    title = "Resume Rules: Audit All Panes…",
    category = "Resume Rules",
    description = "Audit every Rex session and pane to see which programs will survive a server restart (trusted, blocked, or untracked)",
    keywords = "resume trust audit all panes workspace restore restart osc7577",
    args = { json = "boolean?", include_idle = "boolean?" },
    run = function(ctx, args)
      return run_audit_panes(ctx, get_state, args)
    end,
  })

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
    name = "resume_rules_suggest",
    title = "Resume Rules: Suggest Setup…",
    category = "Resume Rules",
    description = "Detect installed and running CLI tools on this machine and generate a tailored rex-resume-rules setup() block",
    keywords = "resume trust suggest setup wizard detect generate config",
    args = { json = "boolean?" },
    run = function(ctx, args)
      return run_suggest_setup(ctx, get_state, args)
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
