-- Standalone Lua 5.1 unit tests (no Rex binary required; runs in CI).
package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path

local render = require("rex-resume-rules.render")

local recorded_sets = {}
local recorded_actions = {}

local function reset_rex(extra)
  recorded_sets = {}
  recorded_actions = {}
  rex = {
    set = function(k, v)
      recorded_sets[k] = v
    end,
    action = function(spec)
      recorded_actions[spec.name] = spec
    end,
    match = render.symbolic_match,
    block = { call = function() return {} end },
    ui = { pick = function() return nil end, input = function() return nil end },
    exec = function() return nil, "stub" end,
  }
  if extra then
    for k, v in pairs(extra) do
      rex[k] = v
    end
  end
end

reset_rex()
local rules = require("rex-resume-rules")
local catalog = require("rex-resume-rules.catalog")

-- 1. All 32 rules load cleanly with dir and follow naming/schema invariants
local all = rules.list()
assert(#all == 32, "expected 32 rules, got " .. #all)
for _, def in ipairs(all) do
  assert(not def.name:find(".", 1, true), "rule name must not contain dot: " .. def.name)
  assert(def.mode == "detect" or def.mode == "osc7577", "invalid mode: " .. tostring(def.mode))
  assert(type(def.summary) == "string" and #def.summary > 0)
  assert(type(def.security_notes) == "string" and #def.security_notes > 0)
  local snippet, err = rules.render_rule(def.name, { dir = "~/code" })
  assert(snippet and snippet:find('rex.set("resume.trust.' .. def.name .. '"', 1, true),
    "render_rule failed for " .. def.name .. ": " .. tostring(err))
end

-- 2. setup() presets="all" with dir registers all 31 rules + 2 actions
reset_rex()
local st = rules.setup({ presets = "all", dir = "~/code", strict = true })
assert(#st.skipped == 0)
local count = 0
for _ in pairs(recorded_sets) do count = count + 1 end
assert(count == 32, "expected 32 rex.set calls, got " .. count)
assert(recorded_actions.resume_rules_inspect and recorded_actions.resume_rules_catalog)

-- 3. setup() without dir skips dir-requiring rules safely
reset_rex()
local st2 = rules.setup({ presets = { "tui", "monitoring" }, disable = { "tig" } })
assert(st2.enabled.lazygit == true)
assert(st2.enabled.gh_dash == true)
assert(st2.enabled.bottom == true)
assert(st2.enabled.tig == nil)
assert(st2.enabled.tail_log == nil)
assert(#st2.skipped == 1 and st2.skipped[1].name == "tail_log")

-- 4. overrides merge/remove flags & env cleanly
reset_rex()
rules.setup({
  dir = "~/src",
  enable = { "k9s", "ssh", "pnpm_dev" },
  actions = false,
  overrides = {
    k9s = { flags = { ["--headless"] = false, ["--logLevel"] = { "keep", values = 1 } } },
    ssh = { hosts = { "devbox" } },
    pnpm_dev = { script = "start" },
  },
})
assert(recorded_actions.resume_rules_inspect == nil)
assert(recorded_sets["resume.trust.k9s"].flags["--headless"] == nil)
assert(recorded_sets["resume.trust.k9s"].flags["--logLevel"][1] == "keep")
assert(recorded_sets["resume.trust.ssh"].command[2][1] == "devbox")
assert(recorded_sets["resume.trust.pnpm_dev"].command[3] == "start")

-- 5. reverse lookup & draft_from_process
assert(#catalog.find_by_program("/opt/homebrew/bin/btm") == 1)
assert(catalog.find_by_program("redis-cli")[1].name == "redis_cli")
local dname, draft = render.draft_from_process(
  { argv0 = "npm run dev", name = "node", argv = { "npm run dev" } },
  "~/code/app"
)
assert(dname == "npm_run_dev")
assert(draft.run[1] == "npm" and draft.run[3] == "dev")

print("ALL LUA 5.1 UNIT TESTS PASSED (" .. #all .. " rules).")
