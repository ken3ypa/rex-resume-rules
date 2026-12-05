local M = {}

local IDENT_PATTERN = "^[%a_][%w_]*$"

---Tag helper for representing rex.match.* calls in rendered Lua snippets.
---@param expr string
---@return table
function M.expr(expr)
  return { __rex_expr = expr }
end

local function is_expr(v)
  return type(v) == "table" and type(v.__rex_expr) == "string"
end

local function is_array(t)
  if type(t) ~= "table" or is_expr(t) then
    return false
  end
  local n = 0
  for k, _ in pairs(t) do
    if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
      return false
    end
    if k > n then
      n = k
    end
  end
  for i = 1, n do
    if t[i] == nil then
      return false
    end
  end
  return n > 0
end

local function sorted_keys(t)
  local keys = {}
  for k, _ in pairs(t) do
    keys[#keys + 1] = k
  end
  table.sort(keys, function(a, b)
    local ta, tb = type(a), type(b)
    if ta == tb then
      return tostring(a) < tostring(b)
    end
    if ta == "number" then
      return true
    end
    if tb == "number" then
      return false
    end
    return tostring(a) < tostring(b)
  end)
  return keys
end

local function quote(s)
  return string.format("%q", tostring(s))
end

local function format_key(k)
  if type(k) == "string" and k:match(IDENT_PATTERN) then
    return k
  end
  return "[" .. quote(k) .. "]"
end

local function is_simple_inline(t)
  if not is_array(t) or #t > 6 then
    return false
  end
  for i = 1, #t do
    local v = t[i]
    local tv = type(v)
    if tv == "table" and not is_expr(v) then
      return false
    end
  end
  return true
end

local function render_value(v, indent)
  local tv = type(v)
  if tv == "string" then
    return quote(v)
  elseif tv == "number" or tv == "boolean" then
    return tostring(v)
  elseif tv == "nil" then
    return "nil"
  elseif is_expr(v) then
    return v.__rex_expr
  elseif tv == "table" then
    if is_simple_inline(v) then
      local parts = {}
      for i = 1, #v do
        parts[i] = render_value(v[i], indent)
      end
      return "{ " .. table.concat(parts, ", ") .. " }"
    end

    if is_array(v) then
      local lines = { "{" }
      local pad = string.rep("  ", indent + 1)
      for i = 1, #v do
        lines[#lines + 1] = pad .. render_value(v[i], indent + 1) .. ","
      end
      lines[#lines + 1] = string.rep("  ", indent) .. "}"
      return table.concat(lines, "\n")
    end

    local keys = sorted_keys(v)
    if #keys == 0 then
      return "{}"
    end

    -- Compact single-line representation for Rex flag specs: { "keep", values = 1 }
    if #keys == 2 and type(v[1]) == "string" and v.values ~= nil then
      return "{ " .. quote(v[1]) .. ", values = " .. render_value(v.values, indent) .. " }"
    end

    local lines = { "{" }
    local pad = string.rep("  ", indent + 1)
    -- Preferred field order for top-level resume rule readability
    local priority = { command = 1, run = 2, dir = 3, detect = 4, env = 5, except = 6, flags = 7 }
    table.sort(keys, function(a, b)
      local pa, pb = priority[a], priority[b]
      if pa and pb then
        return pa < pb
      elseif pa then
        return true
      elseif pb then
        return false
      end
      local ta, tb = type(a), type(b)
      if ta == tb then
        return tostring(a) < tostring(b)
      end
      if ta == "number" then
        return true
      end
      if tb == "number" then
        return false
      end
      return tostring(a) < tostring(b)
    end)

    for i = 1, #keys do
      local k = keys[i]
      local val = v[k]
      if type(k) == "number" then
        lines[#lines + 1] = pad .. render_value(val, indent + 1) .. ","
      else
        lines[#lines + 1] = pad .. format_key(k) .. " = " .. render_value(val, indent + 1) .. ","
      end
    end
    lines[#lines + 1] = string.rep("  ", indent) .. "}"
    return table.concat(lines, "\n")
  end
  return quote(tostring(v))
end

---Render a rex.set("resume.trust.<name>", ...) Lua snippet from a rule table.
---Pass render_match as match provider to emit symbolic rex.match.* expressions.
---@param name string
---@param rule table
---@return string
function M.render_set(name, rule)
  return string.format("rex.set(%q, %s)", "resume.trust." .. name, render_value(rule, 0))
end

---A mock `rex.match` table whose values render symbolically as Lua source.
M.symbolic_match = {
  any = M.expr("rex.match.any"),
  uuid = setmetatable({ __rex_expr = "rex.match.uuid" }, {
    __call = function(_, opts)
      if opts == nil then
        return M.expr("rex.match.uuid")
      end
      return M.expr("rex.match.uuid(" .. render_value(opts, 0) .. ")")
    end,
  }),
  id = setmetatable({ __rex_expr = "rex.match.id" }, {
    __call = function(_, opts)
      if opts == nil then
        return M.expr("rex.match.id")
      end
      return M.expr("rex.match.id(" .. render_value(opts, 0) .. ")")
    end,
  }),
  name = setmetatable({ __rex_expr = "rex.match.name" }, {
    __call = function(_, opts)
      if opts == nil then
        return M.expr("rex.match.name")
      end
      return M.expr("rex.match.name(" .. render_value(opts, 0) .. ")")
    end,
  }),
  under = function(dir)
    return M.expr("rex.match.under(" .. quote(dir) .. ")")
  end,
}

---Sanitize a program name into a valid Rex resume rule name (no dots allowed).
---@param raw string
---@return string
function M.sanitize_rule_name(raw)
  local base = (raw or "tool"):match("([^/\\]+)$") or "tool"
  local cleaned = base:lower():gsub("[^%w_-]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")
  if cleaned == "" then
    return "tool"
  end
  return cleaned
end

local function is_flag(arg)
  return type(arg) == "string" and arg:sub(1, 1) == "-" and #arg > 1
end

---Generate a conservative, safe draft `resume.trust.<name>` rule from a running
---foreground process descriptor (as returned by `com.superlogical.terminal.process`).
---@param fg table
---@param cwd? string
---@return string rule_name
---@return table draft_rule
---@return string[] warnings
function M.draft_from_process(fg, cwd)
  local warnings = {}
  local argv = {}
  if type(fg.argv) == "table" and #fg.argv > 0 then
    for i = 1, #fg.argv do
      if type(fg.argv[i]) == "string" and fg.argv[i] ~= "" then
        argv[#argv + 1] = fg.argv[i]
      end
    end
  end

  local raw_prog = fg.argv0 or argv[1] or fg.name or "tool"
  local prog_base = raw_prog:match("([^/\\]+)$") or raw_prog
  local rule_name = M.sanitize_rule_name(prog_base)

  -- Detect argv0 with spaces (e.g. "npm run dev") where Rex requires `run = { ... }`.
  if prog_base:find("%s") then
    local words = {}
    for w in prog_base:gmatch("%S+") do
      words[#words + 1] = w
    end
    local rule = {
      command = { prog_base },
      run = words,
      detect = true,
    }
    if cwd and cwd ~= "" then
      rule.dir = cwd
    end
    warnings[#warnings + 1] = "Process argv0 contains spaces; generated `run` table. Verify the command and `dir`."
    return rule_name, rule, warnings
  end

  -- Split positional words vs flags conservatively.
  local command = { prog_base }
  local flags = {}
  local has_flags = false
  local i = 2
  while i <= #argv do
    local a = argv[i]
    if is_flag(a) then
      has_flags = true
      local eq = a:find("=", 1, true)
      if eq then
        local flag_name = a:sub(1, eq - 1)
        flags[flag_name] = { "keep", values = 1 }
      elseif i + 1 <= #argv and not is_flag(argv[i + 1]) then
        flags[a] = { "keep", values = 1 }
        i = i + 1
      else
        flags[a] = "keep"
      end
    else
      -- Keep literal positional argument rather than unsafe `rex.match.any`.
      command[#command + 1] = a
    end
    i = i + 1
  end

  local rule = {
    command = command,
    detect = true,
  }
  if cwd and cwd ~= "" then
    rule.dir = cwd
  end
  if has_flags then
    rule.flags = flags
  end

  if fg.name and fg.name ~= prog_base and not prog_base:find(fg.name, 1, true) then
    warnings[#warnings + 1] = string.format(
      "Process name (%s) differs from argv0 (%s); you may need `run = { ... }`.",
      tostring(fg.name),
      tostring(prog_base)
    )
  end
  warnings[#warnings + 1] = "Review kept flags before enabling; drop any flag that executes arbitrary commands."

  return rule_name, rule, warnings
end

return M
