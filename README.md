<div align="center">

# rex-resume-rules

**Curated, security-audited [Program Resume (`resume.trust`)](https://www.superlogical.com/rex/docs/customize/resume-rules) rule packs & workspace recovery auditor for the [Rex](https://www.superlogical.com/rex) terminal workspace.**

*48 audited rules · Pure Lua 5.1 · Zero dependencies · Workspace Audit & Setup Wizard · CI-enforced security invariants*

[![CI](https://img.shields.io/github/actions/workflow/status/ken3ypa/rex-resume-rules/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/ken3ypa/rex-resume-rules/actions/workflows/ci.yml)
[![Rules: 48](https://img.shields.io/badge/Rules-48-2563EB?style=for-the-badge)](#rule-catalog-48-rules)
[![Lua 5.1](https://img.shields.io/badge/Lua-5.1-2C2D72?style=for-the-badge&logo=lua&logoColor=white)](https://www.superlogical.com/rex/docs/reference/lua)
[![License: MIT](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

<p>
  <strong>English</strong> | <a href="README.ja.md">日本語</a>
</p>

<p>
  <a href="#why-rex-resume-rules">Why</a> ·
  <a href="#command-palette--cli-actions">Actions</a> ·
  <a href="#safe-by-default-security-model">Security</a> ·
  <a href="#install">Install</a> ·
  <a href="#rule-catalog-48-rules">Catalog</a> ·
  <a href="#configuration">Config</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<img src="assets/demo.gif" alt="rex-resume-rules workflow demo: Audit All Panes, Inspect Blocked/Untracked Pane, Suggest Setup wizard, and 48-rule catalog" width="900" />

<sub><i>Demo: Audit All Panes across sessions → Copy audited preset or draft rule → Auto-detect tools with Suggest Setup → Zero-warning rex config check</i></sub>

</div>

---

## Why `rex-resume-rules`?

Rex ships built-in Program Resume rules for 8 AI coding agents (`claude`, `codex`, `copilot`, `crush`, `gemini`, `opencode`, `pi`, `vibe`). Every other CLI, TUI, dev server, database shell, or log watcher requires hand-writing `resume.trust.<tool>` flag allowlists, `detect = true` rules, and `run` overrides for processes whose `argv0` differs from their launch command (such as `npm run dev` or macOS `Python`).

`rex-resume-rules` turns Program Resume from manual trial-and-error into a one-line setup:

- **48 security-audited rules across 8 categories** — ready for [Amber](https://github.com/rawnly/amber), [lazy.rex](https://github.com/TaterDoge/lazy.rex), or plain `init.lua`.
- **Workspace-wide recovery audit** — scan every open Rex session and pane to see what will survive a server restart (`TRUSTED`), what is blocked (`untrusted_reason`), and which untracked panes already have a matching preset.
- **Automatic setup wizard** — detect running pane tools and installed CLI binaries in `PATH` to generate a tailored `setup()` or Amber snippet in seconds.
- **CI-enforced safe-by-default rules** — every commit tests all 48 rules against both Lua 5.1 security invariants and the real `rex config check --json` validator.

---

## Command Palette & CLI Actions

By default (`actions = true`), `setup()` registers 4 actions under **`Resume Rules`** in Rex's Command Palette (`Cmd+Shift+P`):

| Action | Name | What it does |
| --- | --- | --- |
| **Resume Rules: Audit All Panes…** | `resume_rules_audit` | Scans **every Rex session & pane**, classifying each as `BLOCKED`, `UNTRACKED` (with matching preset hints), `TRUSTED`, or `IDLE`. Jump to any pane, inspect `untrusted_reason`, copy a preset, or generate a draft rule (`Esc` goes back). |
| **Resume Rules: Inspect Focused Pane** | `resume_rules_inspect` | Queries `process`, `program_resume_records`, and `pwd` on the focused pane, explains any `untrusted_reason`, and copies either a matching preset or a conservative draft `rex.set(...)` rule. |
| **Resume Rules: Suggest Setup…** | `resume_rules_suggest` | Detects tools currently running in Rex panes and installed in `PATH`, then generates a ready-to-paste `require("rex-resume-rules").setup({ ... })` or Amber spec. |
| **Resume Rules: Browse Catalog…** | `resume_rules_catalog` | Fuzzy-searches all 48 rules with enabled/mode status and security notes; copies standalone `rex.set(...)` or `enable` entries (`Esc` returns to catalog). |

### Non-Interactive CLI Usage (`rex do`)

```sh
rex do resume_rules_audit json=true      # JSON recovery readiness report across all sessions
rex do resume_rules_suggest json=true    # JSON list of detected tools + generated setup() snippet
```

---

## Safe-by-Default Security Model

`resume.trust.*` tells Rex which programs are safe to re-execute automatically after a restart. Every rule in `rex-resume-rules` follows strict invariants enforced automatically in [`tests/unit.lua`](tests/unit.lua):

- **No arbitrary code execution flags kept by default**: omits `nvim`/`vim -c`/`--cmd`/`-S`/`-u`, `ssh -o` (`ProxyCommand`), `mosh --ssh`, `emacs --eval`/`-l`, `psql -c`/`-f`, `mysql`/`mycli -e`, `mongosh --eval`/`-f`, `redis-cli --eval`, `sqlite3 -cmd`/`-init`, `cargo watch -s`/`-x`, `lnav -c`/`-f`, `irb -e`, `ipython -c`.
- **No secret/credential environment variables or password flags**: omits `PGPASSWORD`, `MYSQL_PWD`, `REDISCLI_AUTH`, `mysql -p`, `redis-cli -a`/`--pass`, `mongosh --password`.
- **Explicit `dir` trust boundary**: rules that accept file paths (`rex.match.under(dir)`) or launch project dev servers/REPLs set `requires_dir = true` and are safely skipped if you omit `dir`.
- **Read-only subcommand pinning**: `docker_logs`, `kubectl_logs`, `gh_dash`, and `gh_run_watch` match only their read-only subcommands—never `exec`, `run`, `apply`, or `delete`.

---

## Install

### With a Coding Agent (Claude Code / Codex / Antigravity)

Paste this into your agent:

```text
Install ken3ypa/rex-resume-rules in my Rex config (~/.config/rex/init.lua).
Follow https://raw.githubusercontent.com/ken3ypa/rex-resume-rules/main/skills/rex-resume-rules/SKILL.md,
run `rex config check`, and ask before reloading Rex.
```

### With [Amber](https://github.com/rawnly/amber)

```lua
-- ~/.config/rex/init.lua
amber.setup({
  plugins = {
    {
      "ken3ypa/rex-resume-rules",
      opts = {
        dir = "~/src",
        presets = { "tui", "monitoring" },
        enable = { "ssh", "nvim_session", "vite", "psql" },
        overrides = {
          ssh = { hosts = { "devbox", "staging" } },
        },
        keybindings = {
          resume_rules_audit = "ctrl+b>R>a",
          resume_rules_inspect = "ctrl+b>R>i",
        },
      },
    },
  },
})
```

Then install and reload:

```sh
amber install ken3ypa/rex-resume-rules
```

### With [lazy.rex](https://github.com/TaterDoge/lazy.rex)

```lua
return {
  {
    "ken3ypa/rex-resume-rules",
    opts = {
      dir = "~/src",
      presets = { "tui", "monitoring" },
      enable = { "lazygit", "k9s", "nvim_session", "vite" },
    },
  },
}
```

### Manual (`~/.config/rex/init.lua`)

```sh
git clone https://github.com/ken3ypa/rex-resume-rules ~/.config/rex/plugins/rex-resume-rules
```

```lua
-- ~/.config/rex/init.lua
local dir = assert(package.path:match("^(.-)%?%.lua;"))
package.path = dir .. "plugins/rex-resume-rules/lua/?.lua;"
  .. dir .. "plugins/rex-resume-rules/lua/?/init.lua;"
  .. package.path

require("rex-resume-rules").setup({
  dir = "~/src",
  presets = { "tui", "monitoring" },
  enable = { "ssh", "nvim_session", "vite", "psql" },
  overrides = {
    ssh = { hosts = { "devbox", "staging" } },
  },
})
```

Validate and reload:

```sh
rex config check
rex config reload
```

---

## Rule Catalog (48 rules)

### `agents` (1)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `agy` | `osc7577` | No | Antigravity CLI session restore; drops one-shot flags and refuses `-p`/`--print`/`--prompt` |

### `tui` (11)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `lazygit` | `detect` | No | Keeps `--filter`, `--screen-mode`, `--debug`; omits `--use-config-file` / `--git-dir` |
| `gitui` | `detect` | No | Fast Rust Git TUI; keeps `--watcher`, `--logging`; omits custom config/theme paths |
| `k9s` | `detect` | No | Keeps `KUBECONFIG`, `--context`, `-n`/`--namespace`, `-A`, `--readonly`, `-c` |
| `lazydocker` | `detect` | No | Keeps `DOCKER_HOST` / `DOCKER_CONTEXT` and `--debug`; omits `-f` |
| `gh_dash` | `detect` | No | Matches `gh dash` only; omits `--config` |
| `tig` | `detect` | No | Keeps `--all`, `--first-parent` |
| `yazi` | `detect` | No | Resumes in pane cwd; omits `--chooser-file` / `--cwd-file` |
| `lf` | `detect` | No | Resumes in pane cwd; omits `-command`, `-config`, `-selection-path` |
| `ncdu` | `detect` | No | Keeps read-only / display flags (`-r`, `-rr`, `-x`, `--color`) |
| `posting` | `detect` | **Yes** | Terminal HTTP client TUI inside `dir`; omits `--env` / `--config` |
| `harlequin` | `detect` | **Yes** | Terminal SQL IDE inside `dir`; keeps adapter / `--read-only` / `--theme` |

### `monitoring` (9)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `htop` | `detect` | No | Keeps `-d`, `-t`, `-u`, `-s`, `-F` |
| `btop` | `detect` | No | Keeps `-p`, `-u`, `--low-color`, `--utf-force` |
| `bottom` | `detect` | No | Resumes `btm` with display flags; omits `--config_location` |
| `tail_log` | `detect` | **Yes** | `tail -f/-F/-n` restricted to `rex.match.under(dir)` |
| `lnav` | `detect` | **Yes** | Log file navigator restricted to `rex.match.under(dir)`; omits `-c` and `-f` |
| `docker_logs` | `detect` | No | Read-only `docker logs`; optional `containers = { ... }` allowlist |
| `kubectl_logs` | `detect` | No | Read-only `kubectl logs`; keeps `KUBECONFIG`, namespace/context/tail/follow flags |
| `stern` | `detect` | No | Multi-pod Kubernetes log tailing; keeps `KUBECONFIG` and namespace/context/tail flags |
| `gh_run_watch` | `detect` | No | Read-only `gh run watch` for GitHub Actions workflow monitoring |

### `remote` (2)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ssh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `-o` (`ProxyCommand`) and remote commands |
| `mosh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `--ssh` / `--server` |

### `editors` (5)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `nvim_session` | `osc7577` | No | Trusts `nvim -S` strictly under `session_dir` (default `~/.local/state/nvim/sessions`); pairs with `nvim-osc7577` |
| `nvim` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `-c`, `--cmd`, `-S`, `-u`, `-l` |
| `vim` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `-c`, `--cmd`, `-S`, `-u`, `-s` |
| `helix` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; supports `binary = "helix"` |
| `emacs` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `--eval`, `-l`, `--load` |

### `dev` (11)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `npm_dev` | `detect` | **Yes** | Handles npm's rewritten `argv0` (`"npm run dev"`) via `run`; supports `script = "start"` |
| `pnpm_dev` | `detect` | **Yes** | Resumes `pnpm run dev` inside `dir`; supports `script` override |
| `bun_dev` | `detect` | **Yes** | Resumes `bun run dev` inside `dir`; supports `script` override |
| `vite` | `detect` | **Yes** | Vite dev server inside `dir`; keeps `--port`/`-p`/`--host`/`--mode`; omits `--config` |
| `next_dev` | `detect` | **Yes** | `next dev` inside `dir`; keeps port, hostname, and `--turbopack`/`--turbo` |
| `wrangler_dev` | `detect` | **Yes** | Cloudflare Workers `wrangler dev` inside `dir`; keeps port/ip/local/remote/env flags |
| `cargo_watch` | `detect` | **Yes** | Scoped to `dir`; omits `-s` / `-x` arbitrary shell execution by default |
| `air` | `detect` | **Yes** | Go live-reload watcher (`air`) inside `dir`; omits custom `-c` config paths |
| `rails_server` | `detect` | **Yes** | Keeps `-p`, `-b`, `-e` inside `dir` |
| `django_runserver` | `detect` | **Yes** | Handles macOS `Python` `argv0` via `run`; supports `process_name = "python3"` |
| `uvicorn` | `detect` | **Yes** | Python ASGI dev server (`uvicorn <app>`) inside `dir`; keeps `--reload`, `--host`, `--port` |

### `db` (7)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `psql` | `detect` | No | Keeps connection flags & `PG*` env; omits `-c`, `-f`, and `PGPASSWORD` |
| `pgcli` | `detect` | No | Keeps connection flags & `PG*` env; omits `--pgclirc` and `PGPASSWORD` |
| `mycli` | `detect` | No | Interactive MySQL/MariaDB CLI; omits `-p`, `-e`, and `MYSQL_PWD` |
| `mysql` | `detect` | No | Standard MySQL client; omits `-p`, `-e`, `--init-command`, and `MYSQL_PWD` |
| `mongosh` | `detect` | No | MongoDB Shell; keeps host/port/user/tls; omits `--eval`, `-f`, and `--password` |
| `sqlite3` | `detect` | **Yes** | Restricts DB paths via `rex.match.under(dir)`; omits `-cmd` and `-init` |
| `redis_cli` | `detect` | No | Keeps `-h`, `-p`, `-n`, `--tls`, `--sni`; omits `-a`, `--pass`, `--eval`, `REDISCLI_AUTH` |

### `repl` (2)
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ipython` | `detect` | **Yes** | Clean interactive REPL in `dir`; omits `-c`, `-m`, `-i` |
| `irb` | `detect` | **Yes** | Clean interactive Ruby REPL in `dir`; omits `-e`, `-r`, `-I` |

---

## Configuration

```lua
require("rex-resume-rules").setup({
  -- Default trusted directory for rules that require `dir` (single path string
  -- for rules using rex.match.under(dir)).
  dir = "~/src",

  -- Category presets to enable: "all" or a list of category names
  -- ("agents", "tui", "monitoring", "remote", "editors", "dev", "db", "repl").
  presets = { "tui", "monitoring" },

  -- Individual rules to enable in addition to `presets`.
  enable = { "ssh", "nvim_session", "vite", "psql" },

  -- Individual rules to exclude from enabled `presets`.
  disable = { "tig" },

  -- Per-rule options and flag/env merges. Set a flag/env key to `false` to remove it.
  overrides = {
    ssh = { hosts = { "devbox", "staging" } },
    k9s = {
      flags = {
        ["--headless"] = false,
        ["--logLevel"] = { "keep", values = 1 },
      },
    },
  },

  -- Register Command Palette actions (default: true).
  actions = true,

  -- Optional keybindings map: { [action_name] = "<rex key sequence>" }
  keybindings = {},

  -- Raise a Lua error on unknown rule names or missing required `dir` (default: false).
  strict = false,
})
```

---

## Development & Verification

Tests validate every rule, security invariant, override, and generated Lua snippet both in standalone Lua 5.1 and directly against the real `rex config check --json` binary:

```sh
./tests/run.sh
# or specify a custom binary path:
REX_BIN=/path/to/rex ./tests/run.sh
```

An agent skill for automated installation and workspace auditing is bundled at [`skills/rex-resume-rules/SKILL.md`](skills/rex-resume-rules/SKILL.md).

## Contributing & Security

- Contributions and new curated rules are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and [CHANGELOG.md](CHANGELOG.md).
- To report a rule security issue privately, see [SECURITY.md](SECURITY.md).

## License

MIT
