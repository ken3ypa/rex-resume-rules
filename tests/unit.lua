-- Standalone Lua 5.1 unit tests (no Rex binary required; runs in CI).
package.path = "./lua/?.lua;./lua/?/init.lua;" .. package.path

local render = require("rex-resume-rules.render")

local recorded_sets = {}
local recorded_actions = {}
local recorded_bindings = {}

local function reset_rex(extra)
  recorded_sets = {}
  recorded_actions = {}
  recorded_bindings = {}
  rex = {
    set = function(k, v)
      recorded_sets[k] = v
    end,
    action = function(spec)
      recorded_actions[spec.name] = spec
    end,
    bind = function(key, action)
      recorded_bindings[action] = key
    end,
    match = render.symbolic_match,
    call = function() return {} end,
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
local inspect = require("rex-resume-rules.inspect")

-- 1. All 48 rules load cleanly with dir and follow naming/schema invariants
local all = rules.list()
assert(#all == 48, "expected 48 rules, got " .. #all)
for _, def in ipairs(all) do
  assert(not def.name:find(".", 1, true), "rule name must not contain dot: " .. def.name)
  assert(def.mode == "detect" or def.mode == "osc7577", "invalid mode: " .. tostring(def.mode))
  assert(type(def.summary) == "string" and #def.summary > 0)
  assert(type(def.security_notes) == "string" and #def.security_notes > 0)
  local snippet, err = rules.render_rule(def.name, { dir = "~/code" })
  assert(snippet and snippet:find('rex.set("resume.trust.' .. def.name .. '"', 1, true),
    "render_rule failed for " .. def.name .. ": " .. tostring(err))
end

-- 2. Security invariants: no rule keeps arbitrary code-exec flags or secret env vars by default
local FORBIDDEN_FLAGS_ALL = {
  ["--eval"] = true,
  ["--cmd"] = true,
  ["--execute"] = true,
  ["--init-command"] = true,
  ["--ssh"] = true,
  ["-init"] = true,
  ["--password"] = true,
  ["--pass"] = true,
}
local FORBIDDEN_ENV_ALL = {
  PGPASSWORD = true,
  MYSQL_PWD = true,
  REDISCLI_AUTH = true,
  AWS_SECRET_ACCESS_KEY = true,
  GITHUB_TOKEN = true,
  OPENAI_API_KEY = true,
  ANTHROPIC_API_KEY = true,
}
local FORBIDDEN_FLAGS_PER_RULE = {
  ssh = { ["-o"] = true },
  nvim = { ["-c"] = true, ["-S"] = true, ["-u"] = true, ["-l"] = true },
  vim = { ["-c"] = true, ["-S"] = true, ["-u"] = true, ["-s"] = true },
  psql = { ["-c"] = true, ["-f"] = true },
  mysql = { ["-e"] = true, ["-p"] = true },
  mycli = { ["-e"] = true, ["-p"] = true },
  mongosh = { ["-f"] = true },
  redis_cli = { ["-a"] = true },
  irb = { ["-e"] = true, ["-r"] = true },
  ipython = { ["-c"] = true, ["-m"] = true },
  lnav = { ["-c"] = true, ["-f"] = true },
  cargo_watch = { ["-s"] = true, ["-x"] = true },
}

for _, def in ipairs(all) do
  local built, err = rules.build(def.name, { dir = "~/code" })
  assert(built, "build failed for " .. def.name .. ": " .. tostring(err))
  if type(built.flags) == "table" then
    for flag, spec in pairs(built.flags) do
      local action = type(spec) == "table" and spec[1] or spec
      if action == "keep" then
        assert(not FORBIDDEN_FLAGS_ALL[flag], "security invariant violated: " .. def.name .. " keeps " .. flag)
        local per = FORBIDDEN_FLAGS_PER_RULE[def.name]
        if per then
          assert(not per[flag], "security invariant violated: " .. def.name .. " keeps " .. flag)
        end
      end
    end
  end
  if type(built.env) == "table" then
    for env_key, action in pairs(built.env) do
      if action == "keep" then
        assert(not FORBIDDEN_ENV_ALL[env_key], "security invariant violated: " .. def.name .. " keeps secret env " .. env_key)
      end
    end
  end
end

-- 3. setup() presets="all" with dir registers all 48 rules + 4 actions + keybindings
reset_rex()
local st = rules.setup({
  presets = "all",
  dir = "~/code",
  strict = true,
  keybindings = {
    resume_rules_audit = "ctrl+b>R>a",
    resume_rules_inspect = "ctrl+b>R>i",
  },
})
assert(#st.skipped == 0)
local count = 0
for _ in pairs(recorded_sets) do count = count + 1 end
assert(count == 48, "expected 48 rex.set calls, got " .. count)
assert(recorded_actions.resume_rules_audit and recorded_actions.resume_rules_inspect)
assert(recorded_actions.resume_rules_suggest and recorded_actions.resume_rules_catalog)
assert(recorded_bindings.resume_rules_audit == "ctrl+b>R>a")
assert(recorded_bindings.resume_rules_inspect == "ctrl+b>R>i")

-- 4. setup() without dir skips dir-requiring rules safely
reset_rex()
local st2 = rules.setup({ presets = { "tui", "monitoring" }, disable = { "tig" } })
assert(st2.enabled.lazygit == true)
assert(st2.enabled.gitui == true)
assert(st2.enabled.gh_dash == true)
assert(st2.enabled.kubectl_logs == true)
assert(st2.enabled.stern == true)
assert(st2.enabled.bottom == true)
assert(st2.enabled.tig == nil)
assert(st2.enabled.tail_log == nil)
assert(st2.enabled.lnav == nil)
assert(st2.enabled.posting == nil)
assert(st2.enabled.harlequin == nil)
assert(#st2.skipped == 4, "expected 4 dir-requiring skips (posting, harlequin, tail_log, lnav), got " .. #st2.skipped)

-- 5. overrides merge/remove flags & env cleanly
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

-- 6. reverse lookup & draft_from_process
assert(#catalog.find_by_program("/opt/homebrew/bin/btm") == 1)
assert(catalog.find_by_program("redis-cli")[1].name == "redis_cli")
assert(catalog.find_by_program("vite")[1].name == "vite")
assert(catalog.find_by_program("stern")[1].name == "stern")
local dname, draft = render.draft_from_process(
  { argv0 = "npm run dev", name = "node", argv = { "npm run dev" } },
  "~/code/app"
)
assert(dname == "npm_run_dev")
assert(draft.run[1] == "npm" and draft.run[3] == "dev")

-- 7. audit_workspace & suggest_setup & UTF-8 pbcopy env
local clip_env = nil
reset_rex({
  call = function(method, args)
    if method == "session.list" then
      return { sessions = { { session_id = "s1", label = "work" } } }
    elseif method == "session.view" then
      return {
        windows = {
          {
            window_id = "w1",
            label = "main",
            layers = {
              {
                blocks = {
                  { block_id = "b1", creator_name = "com.superlogical.terminal", label = "agent" },
                  { block_id = "b2", creator_name = "com.superlogical.terminal", label = "git" },
                  { block_id = "b3", creator_name = "com.superlogical.terminal", label = "k8s" },
                  { block_id = "b4", creator_name = "com.superlogical.terminal", label = "shell" },
                },
              },
            },
          },
        },
      }
    elseif method == "com.superlogical.terminal.process" then
      if args.block_id == "b1" then
        return { foreground = { name = "claude", argv0 = "claude", cwd = "/Users/dev/code" } }
      elseif args.block_id == "b2" then
        return { foreground = { name = "lazygit", argv0 = "lazygit", cwd = "/Users/dev/code" } }
      elseif args.block_id == "b3" then
        return { foreground = { name = "k9s", argv0 = "k9s", cwd = "/Users/dev/code" } }
      else
        return { foreground = { name = "zsh", argv0 = "-zsh", cwd = "/Users/dev/code" } }
      end
    elseif method == "com.superlogical.terminal.program_resume_records" then
      if args.block_id == "b1" then
        return { records = { { program = "claude", trusted = true, rule = "claude", source = "report" } } }
      elseif args.block_id == "b3" then
        return { records = { { program = "k9s", trusted = false, untrusted_reason = "flag_not_listed", source = "detected" } } }
      end
      return { records = {} }
    end
    return {}
  end,
  exec = function(argv, opts)
    if argv[1] == "/bin/sh" then
      return { ok = true, stdout = "lazygit\nk9s\nbtop\npsql\n" }
    elseif argv[1] == "/usr/bin/pbcopy" then
      clip_env = opts and opts.env
      return { ok = true, stdout = "" }
    end
    return { ok = false, stdout = "" }
  end,
})

local audit = inspect.audit_workspace({ session_id = "s1", block_id = "b2" })
assert(audit.total == 4 and audit.trusted == 1 and audit.blocked == 1 and audit.untracked == 1 and audit.idle == 1)
assert(audit.panes[1].status == "blocked" and audit.panes[1].program == "k9s")
assert(audit.panes[2].status == "untracked" and audit.panes[2].presets[1] == "lazygit")
assert(audit.panes[3].status == "trusted" and audit.panes[3].matched_rule == "claude")

local sug = inspect.suggest_setup({ session_id = "s1", block_id = "b2" }, { dir = "~/src" })
assert(#sug.detected >= 4)
assert(sug.snippet:find('require("rex-resume-rules").setup', 1, true) ~= nil)
assert(sug.amber_snippet:find("plugins = {", 1, true) ~= nil)

local ok_clip = inspect.copy_to_clipboard("日本語ルール")
assert(ok_clip == true and clip_env and clip_env.LC_CTYPE == "UTF-8" and clip_env.LANG == "en_US.UTF-8")

print("ALL LUA 5.1 UNIT TESTS PASSED (" .. #all .. " rules + security invariants + audit/suggest).")
