local catalog = require("rex-resume-rules.catalog")
local inspect = require("rex-resume-rules.inspect")
local render = require("rex-resume-rules.render")

local M = {}

local RULE_FIELDS = {
  command = true,
  run = true,
  dir = true,
  detect = true,
  flags = true,
  env = true,
  except = true,
}

local last_state = {
  dir = nil,
  enabled = {},
  skipped = {},
}

local function shallow_copy(t)
  local out = {}
  for k, v in pairs(t) do
    out[k] = v
  end
  return out
end

local function merge_map(base, patch)
  local out = base and shallow_copy(base) or {}
  for k, v in pairs(patch) do
    if v == false then
      out[k] = nil
    else
      out[k] = v
    end
  end
  if next(out) == nil then
    return nil
  end
  return out
end

local function apply_overrides(rule, override)
  if type(override) ~= "table" then
    return rule
  end
  local out = shallow_copy(rule)
  for k, v in pairs(override) do
    if RULE_FIELDS[k] then
      if (k == "flags" or k == "env") and type(v) == "table" then
        out[k] = merge_map(out[k], v)
      elseif v == false and (k == "flags" or k == "env" or k == "except" or k == "dir") then
        out[k] = nil
      else
        out[k] = v
      end
    end
  end
  return out
end

local function resolve_targets(opts)
  local selected = {}
  local order = {}
  local unknown = {}

  local function add_name(name)
    if not selected[name] then
      selected[name] = true
      order[#order + 1] = name
    end
  end

  local presets = opts.presets
  if presets == "all" then
    local all = catalog.names()
    for i = 1, #all do
      add_name(all[i])
    end
  elseif type(presets) == "table" then
    local valid_cats = catalog.categories()
    for i = 1, #presets do
      local cat = presets[i]
      if valid_cats[cat] then
        local defs = catalog.list(cat)
        for j = 1, #defs do
          add_name(defs[j].name)
        end
      else
        unknown[#unknown + 1] = { name = tostring(cat), reason = "unknown preset category" }
      end
    end
  end

  if type(opts.enable) == "table" then
    for i = 1, #opts.enable do
      local name = opts.enable[i]
      if catalog.get(name) then
        add_name(name)
      else
        unknown[#unknown + 1] = { name = tostring(name), reason = "unknown rule name" }
      end
    end
  end

  local disabled = {}
  if type(opts.disable) == "table" then
    for i = 1, #opts.disable do
      disabled[opts.disable[i]] = true
    end
  end

  local final = {}
  for i = 1, #order do
    if not disabled[order[i]] then
      final[#final + 1] = order[i]
    end
  end
  return final, unknown
end

---Build a single rule table by name without calling rex.set.
---@param name string
---@param opts? { dir?: string|string[], override?: table, match?: table }
---@return table? rule
---@return string? err
function M.build(name, opts)
  opts = opts or {}
  local def = catalog.get(name)
  if not def then
    return nil, "unknown rule: " .. tostring(name)
  end
  local match = opts.match or (rex and rex.match) or render.symbolic_match
  local rule, err = def.build({
    dir = opts.dir,
    opts = opts.override or {},
    match = match,
  })
  if not rule then
    return nil, err
  end
  return apply_overrides(rule, opts.override), nil
end

---Render a rule as a copy-pastable `rex.set("resume.trust.<name>", ...)` Lua snippet.
---@param name string
---@param opts? { dir?: string|string[], override?: table }
---@return string? snippet
---@return string? err
function M.render_rule(name, opts)
  opts = opts or {}
  local rule, err = M.build(name, {
    dir = opts.dir,
    override = opts.override,
    match = render.symbolic_match,
  })
  if not rule then
    return nil, err
  end
  return render.render_set(name, rule), nil
end

---List all available rules (optionally filtered by category).
---@param category? string
---@return table[]
function M.list(category)
  return catalog.list(category)
end

---Get metadata for one rule by name.
---@param name string
---@return table?
function M.get(name)
  return catalog.get(name)
end

---List available preset categories and descriptions.
---@return table<string, string>
function M.categories()
  return catalog.categories()
end

---Return the status snapshot from the latest `setup()` call.
---@return table
function M.status()
  return {
    dir = last_state.dir,
    enabled = shallow_copy(last_state.enabled),
    skipped = shallow_copy(last_state.skipped),
  }
end

---Configure and register built-in `resume.trust.*` rules in Rex's `init.lua`.
---Compatible with Amber, lazy.rex, and plain `require("rex-resume-rules")`.
---@param opts? table
---@param _ctx? AmberPluginContext
---@return table status
function M.setup(opts, _ctx)
  opts = opts or {}
  local overrides = type(opts.overrides) == "table" and opts.overrides or {}
  local strict = opts.strict == true
  local register_actions = opts.actions ~= false

  local state = {
    dir = opts.dir,
    enabled = {},
    skipped = {},
  }

  local names, unknown = resolve_targets(opts)
  for i = 1, #unknown do
    local u = unknown[i]
    state.skipped[#state.skipped + 1] = u
    if strict then
      error("rex-resume-rules: " .. u.reason .. ": " .. u.name)
    end
  end

  for i = 1, #names do
    local name = names[i]
    local rule, err = M.build(name, {
      dir = opts.dir,
      override = overrides[name],
      match = rex.match,
    })
    if rule then
      rex.set("resume.trust." .. name, rule)
      state.enabled[name] = true
    else
      state.skipped[#state.skipped + 1] = { name = name, reason = err or "failed to build rule" }
      if strict then
        error("rex-resume-rules: " .. tostring(err))
      end
    end
  end

  last_state = state

  if register_actions then
    inspect.register_actions(function()
      return last_state
    end)
  end

  if type(opts.keybindings) == "table" and type(rex.bind) == "function" then
    for action_name, key_seq in pairs(opts.keybindings) do
      if type(action_name) == "string" and type(key_seq) == "string" and key_seq ~= "" then
        rex.bind(key_seq, action_name)
      end
    end
  end

  return M.status()
end

return M
