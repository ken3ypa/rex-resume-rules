# rex-resume-rules

Curated, security-audited [Program Resume (`resume.trust`)](https://www.superlogical.com/rex/docs/customize/resume-rules) rule packs and a Command Palette inspector for the [Rex](https://www.superlogical.com/rex) terminal workspace.

Rex ships built-in resume rules for 8 AI coding agents (`claude`, `codex`, `copilot`, `crush`, `gemini`, `opencode`, `pi`, `vibe`). Every other CLI or TUI requires hand-writing `resume.trust.<tool>` flag whitelists, `detect = true` rules, and `run` overrides for processes whose `argv0` differs from their launch command (such as `npm run dev` or macOS Xcode `Python`).

`rex-resume-rules` gives you:

- **32 security-audited rules across 8 categories** — pure Lua 5.1, zero external dependencies, ready for [Amber](https://github.com/rawnly/amber), [lazy.rex](https://github.com/TaterDoge/lazy.rex), or plain `init.lua`.
- **Safe-by-default threat model** — dangerous execution flags (`nvim -c`, `ssh -o`, `psql -c`, `emacs --eval`, `cargo watch -s`, `redis-cli --eval`, `sqlite3 -init`, etc.) and credential env vars (`PGPASSWORD`, `REDISCLI_AUTH`) are omitted by default, and file/dev-server/REPL rules require an explicit trusted `dir`.
- **Command Palette inspector & rule generator** — inspect why the focused pane was blocked (`untrusted_reason`), see matching presets, or generate a conservative `rex.set("resume.trust.<tool>", ...)` draft from the live foreground process.

---

## Install

### With [Amber](https://github.com/rawnly/amber)

```lua
-- ~/.config/rex/init.lua
amber.setup({
  {
    "ken3ypa/rex-resume-rules",
    opts = {
      dir = "~/code",
      presets = { "tui", "monitoring" },
      enable = { "ssh", "nvim_session" },
      overrides = {
        ssh = { hosts = { "devbox", "staging" } },
      },
    },
  },
})
```

### With [lazy.rex](https://github.com/TaterDoge/lazy.rex)

```lua
return {
  {
    "ken3ypa/rex-resume-rules",
    opts = {
      dir = "~/code",
      presets = { "tui", "monitoring" },
      enable = { "lazygit", "k9s", "nvim_session" },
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
  dir = "~/code",
  presets = { "tui", "monitoring" },
  enable = { "ssh", "nvim_session" },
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

## Command Palette Actions

By default (`actions = true`), `setup()` registers two actions in Rex's Command Palette (`Cmd+Shift+P`):

1. **`Resume Rules: Inspect Focused Pane`** (`resume_rules_inspect`)
   - Queries `com.superlogical.terminal.process`, `program_resume_records`, and `pwd`.
   - Explains why a pane is trusted or blocked (`no_rule`, `flag_not_listed`, `wrapped`, `dir_not_allowed`, `program_differs`, etc.).
   - Detects matching presets in `rex-resume-rules` and lets you copy either a preset rule or a conservative draft `rex.set(...)` snippet from the running foreground process.
2. **`Resume Rules: Browse Catalog…`** (`resume_rules_catalog`)
   - Lists all 32 rules with status (`enabled` vs available), mode (`detect` vs `osc7577`), and security notes.
   - Copies either the standalone `rex.set(...)` call or the `enable = { ... }` entry to your clipboard (with a single-line input fallback when no clipboard CLI is available).

---

## Rule Catalog (32 rules)

### `agents`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `agy` | `osc7577` | No | Antigravity CLI session restore; drops one-shot flags and refuses `-p`/`--print`/`--prompt` |

### `tui`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `lazygit` | `detect` | No | Keeps `--filter`, `--screen-mode`, `--debug`; omits `--use-config-file` / `--git-dir` |
| `lazydocker` | `detect` | No | Keeps `DOCKER_HOST` / `DOCKER_CONTEXT` and `--debug`; omits `-f` |
| `k9s` | `detect` | No | Keeps `KUBECONFIG`, `--context`, `-n`/`--namespace`, `-A`, `--readonly`, `-c` |
| `gh_dash` | `detect` | No | Matches `gh dash` only; omits `--config` |
| `tig` | `detect` | No | Keeps `--all`, `--first-parent` |
| `yazi` | `detect` | No | Resumes in pane cwd; omits `--chooser-file` / `--cwd-file` |
| `lf` | `detect` | No | Resumes in pane cwd; omits `-command`, `-config`, `-selection-path` |
| `ncdu` | `detect` | No | Keeps read-only / display flags (`-r`, `-rr`, `-x`, `--color`) |

### `monitoring`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `htop` | `detect` | No | Keeps `-d`, `-t`, `-u`, `-s`, `-F` |
| `btop` | `detect` | No | Keeps `-p`, `-u`, `--low-color`, `--utf-force` |
| `bottom` | `detect` | No | Resumes `btm` with display flags; omits `--config_location` |
| `tail_log` | `detect` | **Yes** | `tail -f/-F/-n` restricted to `rex.match.under(dir)` |
| `docker_logs` | `detect` | No | Matches only read-only `docker logs`; optional `containers = { ... }` allowlist |

### `remote`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ssh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `-o` (`ProxyCommand`) and remote commands |
| `mosh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `--ssh` / `--server` |

### `editors`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `nvim_session` | `osc7577` | No | Trusts `nvim -S` strictly under `session_dir` (default `~/.local/state/nvim/sessions`); pairs with `nvim-osc7577` |
| `nvim` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `-c`, `--cmd`, `-S`, `-u`, `-l` |
| `helix` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; supports `binary = "helix"` |
| `emacs` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `--eval`, `-l`, `--load` |

### `dev`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `npm_dev` | `detect` | **Yes** | Handles npm's rewritten `argv0` (`"npm run dev"`) via `run`; supports `script = "start"` |
| `pnpm_dev` | `detect` | **Yes** | Resumes `pnpm run dev` inside `dir`; supports `script` override |
| `bun_dev` | `detect` | **Yes** | Resumes `bun run dev` inside `dir`; supports `script` override |
| `cargo_watch` | `detect` | **Yes** | Scoped to `dir`; omits `-s` / `-x` arbitrary shell execution by default |
| `rails_server` | `detect` | **Yes** | Keeps `-p`, `-b`, `-e` inside `dir` |
| `django_runserver` | `detect` | **Yes** | Handles macOS `Python` `argv0` via `run`; supports `process_name = "python3"` |

### `db`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `psql` | `detect` | No | Keeps connection flags & `PG*` env; omits `-c`, `-f`, and `PGPASSWORD` |
| `pgcli` | `detect` | No | Keeps connection flags & `PG*` env; omits `--pgclirc` and `PGPASSWORD` |
| `sqlite3` | `detect` | **Yes** | Restricts DB paths via `rex.match.under(dir)`; omits `-cmd` and `-init` |
| `redis_cli` | `detect` | No | Keeps `-h`, `-p`, `-n`, `--tls`, `--sni`; omits `-a`, `--pass`, `--eval`, `REDISCLI_AUTH` |

### `repl`
| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ipython` | `detect` | **Yes** | Clean interactive REPL in `dir`; omits `-c`, `-m`, `-i` |
| `irb` | `detect` | **Yes** | Clean interactive Ruby REPL in `dir`; omits `-e`, `-r`, `-I` |

---

## Configuration Options

```lua
require("rex-resume-rules").setup({
  -- Default trusted directory for rules that require `dir` (single path string
  -- for rules using rex.match.under(dir)).
  dir = "~/code",

  -- Category presets to enable: "all" or a list of category names
  -- ("agents", "tui", "monitoring", "remote", "editors", "dev", "db", "repl").
  presets = { "tui", "monitoring" },

  -- Individual rules to enable in addition to `presets`.
  enable = { "ssh", "nvim_session" },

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

  -- Raise a Lua error on unknown rule names or missing required `dir` (default: false).
  strict = false,
})
```

---

## Development & Verification

Tests validate every rule, override, and generated Lua snippet both in standalone Lua 5.1 and directly against the real `rex config check --json` binary:

```sh
./tests/run.sh
# or specify a custom binary path:
REX_BIN=/path/to/rex ./tests/run.sh
```

## Contributing a Rule

Each rule is a single self-contained file in `lua/rex-resume-rules/rules/<name>.lua`.

1. Name the rule without dots (`my_tool`, not `my.tool`).
2. Never allow arbitrary code execution flags (`-c`, `-e`, `--eval`, `-o ProxyCommand`, `-x`, etc.) by default.
3. Require `dir` (`requires_dir = true`) for rules that accept file paths or launch project scripts.
4. Register the name in `lua/rex-resume-rules/catalog.lua` and run `./tests/run.sh` to confirm `rex config check --json` reports zero diagnostics.

## License

MIT
