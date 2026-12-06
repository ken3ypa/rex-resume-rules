local M = {}

local MODULE_PREFIX = "rex-resume-rules.rules."

local RULE_NAMES = {
  "agy",
  "air",
  "bottom",
  "btop",
  "bun_dev",
  "cargo_watch",
  "django_runserver",
  "docker_logs",
  "emacs",
  "gh_dash",
  "gh_run_watch",
  "gitui",
  "harlequin",
  "helix",
  "htop",
  "ipython",
  "irb",
  "k9s",
  "kubectl_logs",
  "lazydocker",
  "lazygit",
  "lf",
  "lnav",
  "mongosh",
  "mosh",
  "mycli",
  "mysql",
  "ncdu",
  "next_dev",
  "npm_dev",
  "nvim",
  "nvim_session",
  "pgcli",
  "pnpm_dev",
  "posting",
  "psql",
  "rails_server",
  "redis_cli",
  "sqlite3",
  "ssh",
  "stern",
  "tail_log",
  "tig",
  "uvicorn",
  "vim",
  "vite",
  "wrangler_dev",
  "yazi",
}

local CATEGORIES = {
  agents = "Coding agents not yet built into Rex (agy)",
  tui = "Interactive TUIs (lazygit, gitui, k9s, lazydocker, gh_dash, tig, yazi, lf, ncdu, posting, harlequin)",
  monitoring = "Process & log monitors (htop, btop, bottom, tail_log, docker_logs, kubectl_logs, stern, gh_run_watch, lnav)",
  remote = "Remote shells (ssh, mosh)",
  editors = "Terminal editors (nvim_session, nvim, vim, helix, emacs)",
  dev = "Dev servers & watchers (npm_dev, pnpm_dev, bun_dev, vite, next_dev, wrangler_dev, cargo_watch, air, rails_server, django_runserver, uvicorn)",
  db = "Database shells (psql, pgcli, mycli, mysql, mongosh, sqlite3, redis_cli)",
  repl = "Interactive REPLs (ipython, irb)",
}

local cache = nil

local function ensure_loaded()
  if cache then
    return cache
  end
  local by_name = {}
  local by_category = {}
  local by_program = {}

  for i = 1, #RULE_NAMES do
    local name = RULE_NAMES[i]
    local def = require(MODULE_PREFIX .. name)
    by_name[name] = def

    by_category[def.category] = by_category[def.category] or {}
    by_category[def.category][#by_category[def.category] + 1] = def

    if type(def.programs) == "table" then
      for j = 1, #def.programs do
        local prog = def.programs[j]:lower()
        by_program[prog] = by_program[prog] or {}
        by_program[prog][#by_program[prog] + 1] = def
      end
    end
  end

  cache = {
    names = RULE_NAMES,
    by_name = by_name,
    by_category = by_category,
    by_program = by_program,
  }
  return cache
end

---@return string[]
function M.names()
  local out = {}
  for i = 1, #RULE_NAMES do
    out[i] = RULE_NAMES[i]
  end
  return out
end

---@return table<string, string>
function M.categories()
  local out = {}
  for k, v in pairs(CATEGORIES) do
    out[k] = v
  end
  return out
end

---@param name string
---@return table?
function M.get(name)
  return ensure_loaded().by_name[name]
end

---@param category? string
---@return table[]
function M.list(category)
  local c = ensure_loaded()
  if category then
    local list = c.by_category[category] or {}
    local copy = {}
    for i = 1, #list do
      copy[i] = list[i]
    end
    return copy
  end
  local all = {}
  for i = 1, #c.names do
    all[i] = c.by_name[c.names[i]]
  end
  return all
end

---@param program string
---@return table[]
function M.find_by_program(program)
  if type(program) ~= "string" or program == "" then
    return {}
  end
  local c = ensure_loaded()
  local key = (program:match("([^/\\]+)$") or program):lower()
  local matches = c.by_program[key] or c.by_program[program:lower()] or {}
  local copy = {}
  for i = 1, #matches do
    copy[i] = matches[i]
  end
  return copy
end

return M
