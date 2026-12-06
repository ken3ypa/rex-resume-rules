# Rule catalog (48 rules)

All 48 built-in `resume.trust` rules grouped by category. Rules marked **Yes** under "Requires `dir`" are skipped unless `dir` is configured.

## `agents` (1)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `agy` | `osc7577` | No | Antigravity CLI session restore; drops one-shot flags and refuses `-p`/`--print`/`--prompt` |

## `tui` (11)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `lazygit` | `detect` | No | Keeps `--filter`, `--screen-mode`, `--debug`; omits `--use-config-file` / `--git-dir` |
| `gitui` | `detect` | No | Rust Git TUI; keeps `--watcher`, `--logging`; omits custom config/theme paths |
| `k9s` | `detect` | No | Keeps `KUBECONFIG`, `--context`, `-n`/`--namespace`, `-A`, `--readonly`, `-c` |
| `lazydocker` | `detect` | No | Keeps `DOCKER_HOST` / `DOCKER_CONTEXT` and `--debug`; omits `-f` |
| `gh_dash` | `detect` | No | Matches `gh dash` only; omits `--config` |
| `tig` | `detect` | No | Keeps `--all`, `--first-parent` |
| `yazi` | `detect` | No | Resumes in pane cwd; omits `--chooser-file` / `--cwd-file` |
| `lf` | `detect` | No | Resumes in pane cwd; omits `-command`, `-config`, `-selection-path` |
| `ncdu` | `detect` | No | Keeps read-only / display flags (`-r`, `-rr`, `-x`, `--color`) |
| `posting` | `detect` | **Yes** | Terminal HTTP client TUI inside `dir`; omits `--env` / `--config` |
| `harlequin` | `detect` | **Yes** | Terminal SQL IDE inside `dir`; keeps adapter / `--read-only` / `--theme` |

## `monitoring` (9)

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

## `remote` (2)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ssh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `-o` (`ProxyCommand`) and remote commands |
| `mosh` | `detect` | No | Supports `hosts = { ... }` allowlist; omits `--ssh` / `--server` |

## `editors` (5)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `nvim_session` | `osc7577` | No | Trusts `nvim -S` only under `session_dir` (default `~/.local/state/nvim/sessions`); pairs with `nvim-osc7577` |
| `nvim` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `-c`, `--cmd`, `-S`, `-u`, `-l` |
| `vim` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `-c`, `--cmd`, `-S`, `-u`, `-s` |
| `helix` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; supports `binary = "helix"` |
| `emacs` | `detect` | **Yes** | File args restricted to `rex.match.under(dir)`; omits `--eval`, `-l`, `--load` |

## `dev` (11)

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

## `db` (7)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `psql` | `detect` | No | Keeps connection flags & `PG*` env; omits `-c`, `-f`, and `PGPASSWORD` |
| `pgcli` | `detect` | No | Keeps connection flags & `PG*` env; omits `--pgclirc` and `PGPASSWORD` |
| `mycli` | `detect` | No | Interactive MySQL/MariaDB CLI; omits `-p`, `-e`, and `MYSQL_PWD` |
| `mysql` | `detect` | No | Standard MySQL client; omits `-p`, `-e`, `--init-command`, and `MYSQL_PWD` |
| `mongosh` | `detect` | No | MongoDB Shell; keeps host/port/user/tls; omits `--eval`, `-f`, and `--password` |
| `sqlite3` | `detect` | **Yes** | Restricts DB paths via `rex.match.under(dir)`; omits `-cmd` and `-init` |
| `redis_cli` | `detect` | No | Keeps `-h`, `-p`, `-n`, `--tls`, `--sni`; omits `-a`, `--pass`, `--eval`, `REDISCLI_AUTH` |

## `repl` (2)

| Rule | Mode | Requires `dir` | Notes |
| --- | --- | --- | --- |
| `ipython` | `detect` | **Yes** | Interactive Python REPL in `dir`; omits `-c`, `-m`, `-i` |
| `irb` | `detect` | **Yes** | Interactive Ruby REPL in `dir`; omits `-e`, `-r`, `-I` |
