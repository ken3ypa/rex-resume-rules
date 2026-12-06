#!/usr/bin/env python3
"""End-to-end verification of rex-resume-rules using the real `rex config check --json`."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_REX_PATHS = [
    os.environ.get("REX_BIN"),
    shutil.which("rex"),
    "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex",
]


def find_rex() -> str:
    for candidate in DEFAULT_REX_PATHS:
        if candidate and os.path.isfile(candidate) and os.access(candidate, os.X_OK):
            return candidate
    raise SystemExit("ERROR: Could not find `rex` binary. Set REX_BIN=/path/to/rex.")


def run_check(rex_bin: str, lua_source: str) -> dict:
    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as tf:
        tf.write(lua_source)
        path = tf.name
    try:
        proc = subprocess.run(
            [rex_bin, "config", "check", path, "--json"],
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            raise AssertionError(
                f"rex config check failed (exit {proc.returncode}):\nSTDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
            )
        return json.loads(proc.stdout)
    finally:
        os.unlink(path)


def preamble() -> str:
    lua_dir = str(REPO_ROOT / "lua")
    return f"""package.path = {json.dumps(lua_dir + '/?.lua;' + lua_dir + '/?/init.lua;')} .. package.path\n"""


def custom_rules(report: dict) -> dict:
    return {r["name"]: r for r in report["resume_rules"] if not r.get("built_in")}


def test_all_presets_with_dir(rex_bin: str) -> None:
    src = preamble() + """
local rules = require("rex-resume-rules")
local status = rules.setup({
  presets = "all",
  dir = "~/code",
  strict = true,
})
assert(#status.skipped == 0, "expected 0 skipped rules")
"""
    report = run_check(rex_bin, src)
    assert report["diagnostics"] == [], f"Unexpected diagnostics: {report['diagnostics']}"
    assert report["resume_rules_omitted"] == [], f"Unexpected omitted rules: {report['resume_rules_omitted']}"

    cr = custom_rules(report)
    expected = {
        "agy", "air", "bottom", "btop", "bun_dev", "cargo_watch", "django_runserver",
        "docker_logs", "emacs", "gh_dash", "gh_run_watch", "gitui", "harlequin",
        "helix", "htop", "ipython", "irb", "k9s", "kubectl_logs", "lazydocker",
        "lazygit", "lf", "lnav", "mongosh", "mosh", "mycli", "mysql", "ncdu",
        "next_dev", "npm_dev", "nvim", "nvim_session", "pgcli", "pnpm_dev",
        "posting", "psql", "rails_server", "redis_cli", "sqlite3", "ssh",
        "stern", "tail_log", "tig", "uvicorn", "vim", "vite", "wrangler_dev", "yazi",
    }
    assert set(cr.keys()) == expected, f"Rule mismatch: got {sorted(cr.keys())}"

    action_names = {a["name"] for a in report["actions"]}
    assert {
        "resume_rules_audit",
        "resume_rules_inspect",
        "resume_rules_suggest",
        "resume_rules_catalog",
    }.issubset(action_names), (
        f"Missing actions: {action_names}"
    )
    print(f"[PASS] all 48 presets + 4 actions verified (0 diagnostics)")


def test_presets_without_dir_skips_dir_required(rex_bin: str) -> None:
    src = preamble() + """
local rules = require("rex-resume-rules")
local status = rules.setup({
  presets = { "tui", "monitoring" },
  disable = { "tig" },
})
assert(status.enabled.lazygit == true)
assert(status.enabled.k9s == true)
assert(status.enabled.tig == nil)
assert(status.enabled.tail_log == nil)
assert(#status.skipped == 4)
"""
    report = run_check(rex_bin, src)
    assert report["diagnostics"] == [], f"Unexpected diagnostics: {report['diagnostics']}"
    cr = custom_rules(report)
    assert set(cr.keys()) == {
        "bottom", "btop", "docker_logs", "gh_dash", "gh_run_watch", "gitui", "htop",
        "k9s", "kubectl_logs", "lazydocker", "lazygit", "lf", "ncdu", "stern", "yazi",
    }
    print("[PASS] category presets + disable + safe skip for missing dir")


def test_overrides_and_merges(rex_bin: str) -> None:
    src = preamble() + """
local rules = require("rex-resume-rules")
rules.setup({
  dir = "~/src",
  enable = { "ssh", "k9s", "npm_dev", "helix", "nvim_session" },
  actions = false,
  overrides = {
    ssh = { hosts = { "devbox", "prod-bastion" } },
    k9s = {
      flags = {
        ["--headless"] = false,
        ["--logLevel"] = { "keep", values = 1 },
      },
    },
    npm_dev = { script = "start" },
    helix = { binary = "helix" },
    nvim_session = { session_dir = "~/.local/state/nvim/my-sessions" },
  },
})
"""
    report = run_check(rex_bin, src)
    assert report["diagnostics"] == [], f"Unexpected diagnostics: {report['diagnostics']}"
    assert report["actions"] == [], f"Expected no actions when actions=false, got {report['actions']}"

    cr = custom_rules(report)
    assert cr["ssh"]["rule"]["command"] == ["ssh", ["devbox", "prod-bastion"]]
    assert "--headless" not in cr["k9s"]["rule"]["flags"]
    assert cr["k9s"]["rule"]["flags"]["--logLevel"] == {"1": "keep", "values": 1}
    assert cr["npm_dev"]["rule"]["command"] == ["npm run start"]
    assert cr["npm_dev"]["rule"]["run"] == ["npm", "run", "start"]
    assert cr["helix"]["rule"]["command"][0] == "helix"
    assert cr["nvim_session"]["rule"]["command"][2]["dir"] == "~/.local/state/nvim/my-sessions"
    print("[PASS] overrides, flag merge/removal, and actions=false")


def test_rendered_snippets_roundtrip(rex_bin: str) -> None:
    # Use rex itself to render all 21 rules into Lua source, then check the rendered source with rex!
    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as out_tf:
        rendered_path = out_tf.name

    gen_src = preamble() + f"""
local rules = require("rex-resume-rules")
local render = require("rex-resume-rules.render")

local chunks = {{}}
for _, def in ipairs(rules.list()) do
  local snippet, err = rules.render_rule(def.name, {{ dir = "~/code" }})
  assert(snippet, "render_rule failed for " .. def.name .. ": " .. tostring(err))
  chunks[#chunks + 1] = snippet
end

-- Also test draft_from_process() snippets roundtrip!
local draft_cases = {{
  {{ fg = {{ argv0 = "npm run dev", name = "node", argv = {{ "npm run dev" }} }}, cwd = "~/code/app" }},
  {{ fg = {{ argv0 = "k9s", name = "k9s", argv = {{ "k9s", "-n", "prod", "--readonly" }} }}, cwd = "~/code" }},
  {{ fg = {{ argv0 = "/usr/bin/ssh", name = "ssh", argv = {{ "ssh", "-p", "2222", "devbox" }} }}, cwd = nil }},
}}
for idx, c in ipairs(draft_cases) do
  local name, draft = render.draft_from_process(c.fg, c.cwd)
  chunks[#chunks + 1] = render.render_set("draft_" .. idx .. "_" .. name, draft)
end

local f = assert(io.open({json.dumps(rendered_path)}, "w"))
f:write(table.concat(chunks, "\\n\\n") .. "\\n")
f:close()
"""
    try:
        gen_report = run_check(rex_bin, gen_src)
        assert gen_report["diagnostics"] == [], f"Generator diagnostics: {gen_report['diagnostics']}"

        rendered_src = Path(rendered_path).read_text()
        verify_report = run_check(rex_bin, rendered_src)
        assert verify_report["diagnostics"] == [], (
            f"Rendered Lua had diagnostics:\n{verify_report['diagnostics']}\n\nSOURCE:\n{rendered_src}"
        )
        assert verify_report["resume_rules_omitted"] == [], (
            f"Rendered rules omitted: {verify_report['resume_rules_omitted']}"
        )
        cr = custom_rules(verify_report)
        assert len(cr) == 51, f"Expected 48 rendered catalog rules + 3 drafts = 51, got {len(cr)}"
        print("[PASS] all 48 rendered snippets + 3 process drafts validated via rex config check")
    finally:
        if os.path.exists(rendered_path):
            os.unlink(rendered_path)


def test_inspector_and_catalog_lookup(rex_bin: str) -> None:
    src = preamble() + """
local catalog = require("rex-resume-rules.catalog")
local render = require("rex-resume-rules.render")

local m1 = catalog.find_by_program("/opt/homebrew/bin/lazygit")
assert(#m1 == 1 and m1[1].name == "lazygit")

local m2 = catalog.find_by_program("nvim")
assert(#m2 == 2, "expected nvim and nvim_session presets")

local m3 = catalog.find_by_program("npm run dev")
assert(#m3 == 1 and m3[1].name == "npm_dev")

assert(render.sanitize_rule_name("/usr/local/bin/my.tool-1") == "my_tool-1")
"""
    report = run_check(rex_bin, src)
    assert report["diagnostics"] == [], f"Unexpected diagnostics: {report['diagnostics']}"
    print("[PASS] catalog reverse-lookup & rule name sanitization")


def test_inspect_action_callbacks(rex_bin: str) -> None:
    # Exercise both Command Palette action callbacks with stubbed Rex runtime APIs.
    src = preamble() + """
local inspect = require("rex-resume-rules.inspect")

local registered = {}
local saved_action = rex.action
local saved_block = rex.block
local saved_ui = rex.ui
local saved_exec = rex.exec

local copied_text = nil
local pick_calls = {}
local input_calls = {}

local ok, err = pcall(function()
  local fake_rex = setmetatable({
    action = function(spec)
      registered[spec.name] = spec
    end,
    block = {
      call = function(_, method)
        if method == "process" then
          return { foreground = { argv0 = "k9s", name = "k9s", pid = 4242, argv = { "k9s", "-n", "prod", "--readonly" } } }
        elseif method == "program_resume_records" then
          return { records = { { program = "k9s", trusted = false, untrusted_reason = "no_rule", source = "detected" } } }
        elseif method == "pwd" then
          return { pwd = "file://localhost/Users/dev/code/demo" }
        end
        return {}
      end,
    },
    ui = {
      pick = function(opts)
        pick_calls[#pick_calls + 1] = opts
        if opts.title:find("Inspect Focused Pane", 1, true) then
          return "generate_draft"
        elseif opts.title:find("Catalog", 1, true) then
          return "lazygit"
        elseif opts.title:find("Rule: lazygit", 1, true) then
          return "copy_rex_set"
        elseif opts.title:find("copied via", 1, true) then
          return "view"
        end
        return nil
      end,
      input = function(opts)
        input_calls[#input_calls + 1] = opts
        return opts.value
      end,
    },
    exec = function(argv, opts)
      if argv[1] == "/usr/bin/pbcopy" or argv[1] == "pbcopy" then
        copied_text = opts and opts.stdin
        return { ok = true, code = 0, stdout = "", stderr = "", timed_out = false }
      end
      return nil, "not found"
    end,
  }, { __index = rex })

  local orig_rex = rex
  rex = fake_rex
  inspect.register_actions(function()
    return { dir = "~/code", enabled = { lazygit = true }, skipped = {} }
  end)

  assert(registered.resume_rules_inspect, "inspect action missing")
  assert(registered.resume_rules_catalog, "catalog action missing")

  registered.resume_rules_inspect.run()
  assert(copied_text and copied_text:find('rex.set("resume.trust.k9s"', 1, true), "expected drafted k9s snippet")
  assert(#input_calls == 1, "expected view fallback to open input box")

  copied_text = nil
  registered.resume_rules_catalog.run()
  assert(copied_text and copied_text:find('rex.set("resume.trust.lazygit"', 1, true), "expected lazygit catalog snippet")

  rex = orig_rex
end)

assert(ok, "inspector callback test failed: " .. tostring(err))
"""
    report = run_check(rex_bin, src)
    assert report["diagnostics"] == [], f"Unexpected diagnostics: {report['diagnostics']}"
    print("[PASS] inspect & catalog interactive callbacks (with mocked Rex UI/block/clipboard)")


def main() -> int:
    rex_bin = find_rex()
    print(f"Using Rex binary: {rex_bin}")
    test_all_presets_with_dir(rex_bin)
    test_presets_without_dir_skips_dir_required(rex_bin)
    test_overrides_and_merges(rex_bin)
    test_rendered_snippets_roundtrip(rex_bin)
    test_inspector_and_catalog_lookup(rex_bin)
    test_inspect_action_callbacks(rex_bin)
    print("\nALL TESTS PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
