# rex-resume-rules

[![CI](https://img.shields.io/github/actions/workflow/status/ken3ypa/rex-resume-rules/ci.yml?branch=main&label=CI)](https://github.com/ken3ypa/rex-resume-rules/actions/workflows/ci.yml)
[![Rules: 48](https://img.shields.io/badge/Rules-48-2563EB)](docs/RULES.md)
[![Lua 5.1](https://img.shields.io/badge/Lua-5.1-2C2D72)](https://www.superlogical.com/rex/docs/reference/lua)
[![License: MIT](https://img.shields.io/badge/License-MIT-green)](LICENSE)

[Program Resume (`resume.trust`)](https://www.superlogical.com/rex/docs/customize/resume-rules) rule packs and a workspace recovery auditor for [Rex](https://www.superlogical.com/rex).

Rex includes built-in resume rules for 8 coding agents. For other CLIs, TUIs, dev servers, database shells, or log watchers, you normally have to write `resume.trust.<tool>` rules by hand, including flag allowlists and `run` overrides for processes whose `argv0` differs from their launch command.

rex-resume-rules ships 48 pure Lua 5.1 rules across 8 categories with no external dependencies, plus Command Palette actions to audit open panes and generate a matching config for your machine.

![rex-resume-rules demo](assets/demo.gif)

## Actions

When `actions = true` (the default), `setup()` registers 4 actions under Resume Rules in Rex's Command Palette (Cmd+Shift+P). Press Esc in submenus to go back.

| Action | ID | Description |
| --- | --- | --- |
| Resume Rules: Audit All Panes… | `resume_rules_audit` | Scans all Rex sessions and panes, groups them into blocked, untracked, trusted, and idle, and lets you jump to panes or copy matching presets/draft rules. |
| Resume Rules: Inspect Focused Pane | `resume_rules_inspect` | Inspects the focused pane's process and resume records, explains why it is untrusted, and copies a matching preset or draft `rex.set(...)` rule. |
| Resume Rules: Suggest Setup… | `resume_rules_suggest` | Inspects running panes and binaries in PATH, then copies a `setup()` block or Amber plugin spec for your machine. |
| Resume Rules: Browse Catalog… | `resume_rules_catalog` | Fuzzy-searches all 48 rules with status, resume mode, and security notes, and copies a standalone `rex.set(...)` block or `enable` entry. |

### CLI usage

```sh
rex do resume_rules_audit json=true      # JSON recovery report across all sessions
rex do resume_rules_suggest json=true    # JSON list of detected tools and setup() snippet
```

## Rule catalog

48 rules across 8 categories. See [docs/RULES.md](docs/RULES.md) for the full table of flags, modes, and options.

| Category | Count | Examples |
| --- | ---: | --- |
| `agents` | 1 | agy |
| `tui` | 11 | lazygit, gitui, k9s, lazydocker, gh_dash, tig, yazi, lf, ncdu, posting, harlequin |
| `monitoring` | 9 | htop, btop, bottom, tail_log, lnav, docker_logs, kubectl_logs, stern, gh_run_watch |
| `remote` | 2 | ssh, mosh |
| `editors` | 5 | nvim_session, nvim, vim, helix, emacs |
| `dev` | 11 | npm_dev, pnpm_dev, bun_dev, vite, next_dev, wrangler_dev, cargo_watch, air, rails_server, django_runserver, uvicorn |
| `db` | 7 | psql, pgcli, mycli, mysql, mongosh, sqlite3, redis_cli |
| `repl` | 2 | ipython, irb |

## Security model

`resume.trust.*` controls which programs Rex re-executes automatically after a server restart. Every built-in rule enforces four invariants checked automatically in [tests/unit.lua](tests/unit.lua):

- Arbitrary code execution flags are omitted by default (such as editor `-c`/`--cmd`/`-S`/`--eval`, `ssh -o`, database `-c`/`-e`/`--eval`/`-f`, and `cargo watch -x`/`-s`).
- Credential environment variables and password flags are omitted by default (`PGPASSWORD`, `MYSQL_PWD`, `REDISCLI_AUTH`, `mysql -p`, `redis-cli -a`, `mongosh --password`).
- Rules that accept file paths or launch project dev servers/REPLs set `requires_dir = true` and are skipped unless `dir` is configured.
- Container, Kubernetes, and GitHub CLI rules (`docker_logs`, `kubectl_logs`, `gh_dash`, `gh_run_watch`) match only read-only subcommands.

## Install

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
      },
    },
  },
})
```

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
      enable = { "ssh", "nvim_session", "vite", "psql" },
    },
  },
}
```

### Manual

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
})
```

Check the config and reload Rex:

```sh
rex config check
rex config reload
```

## Configuration

```lua
require("rex-resume-rules").setup({
  -- Trusted root directory for rules that require dir (uses rex.match.under(dir)).
  dir = "~/src",

  -- Category presets to enable: "all" or a list of category names.
  presets = { "tui", "monitoring" },

  -- Individual rules to enable in addition to presets.
  enable = { "ssh", "nvim_session", "vite", "psql" },

  -- Individual rules to exclude from enabled presets.
  disable = { "tig" },

  -- Per-rule options and flag/env merges. Set a flag/env key to false to remove it.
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

  -- Optional keybindings map: { [action_id] = "<rex key sequence>" }
  keybindings = {
    -- resume_rules_audit = "ctrl+b>R>a",
    -- resume_rules_inspect = "ctrl+b>R>i",
  },

  -- Raise a Lua error on unknown rule names or missing required dir (default: false).
  strict = false,
})
```

## Development

Tests check every rule, security invariant, override, and generated Lua snippet in Lua 5.1 and against `rex config check --json`:

```sh
./tests/run.sh
# or specify a custom binary path:
REX_BIN=/path/to/rex ./tests/run.sh
```

See [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), and [CHANGELOG.md](CHANGELOG.md). An agent skill for installation and workspace auditing is included at [skills/rex-resume-rules/SKILL.md](skills/rex-resume-rules/SKILL.md).

## License

MIT. See [LICENSE](LICENSE).
