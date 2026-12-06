<div align="center">

# rex-resume-rules

**[Rex](https://www.superlogical.com/rex) ターミナルワークスペース向けのセキュリティ監査済み [Program Resume (`resume.trust`)](https://www.superlogical.com/rex/docs/customize/resume-rules) ルール集 & ワークスペース復元監査プラグイン**

*48 ルール収録 · Pure Lua 5.1 · 外部依存ゼロ · 全ペイン復元監査 & 自動設定ウィザード · CI セキュリティ不変条件検証*

[![CI](https://img.shields.io/github/actions/workflow/status/ken3ypa/rex-resume-rules/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/ken3ypa/rex-resume-rules/actions/workflows/ci.yml)
[![Rules: 48](https://img.shields.io/badge/Rules-48-2563EB?style=for-the-badge)](#ルールカタログ48-ルール)
[![Lua 5.1](https://img.shields.io/badge/Lua-5.1-2C2D72?style=for-the-badge&logo=lua&logoColor=white)](https://www.superlogical.com/rex/docs/reference/lua)
[![License: MIT](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

<p>
  <a href="README.md">English</a> | <strong>日本語</strong>
</p>

<p>
  <a href="#なぜ-rex-resume-rules-か">特徴</a> ·
  <a href="#コマンドパレット--cli-アクション">アクション</a> ·
  <a href="#safe-by-default-セキュリティモデル">セキュリティ</a> ·
  <a href="#インストール">インストール</a> ·
  <a href="#ルールカタログ48-ルール">カタログ</a> ·
  <a href="#設定オプション">設定</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<img src="assets/demo.gif" alt="rex-resume-rules デモ：全ペイン復元監査、Blocked/Untracked ペイン診断、Suggest Setup ウィザード、48 ルールカタログ" width="900" />

<sub><i>デモ：全セッション横断の復元監査 → 監査済みプリセット/ドラフトをコピー → Suggest Setup で環境自動検出 → 0 warnings で rex config check</i></sub>

</div>

---

## なぜ `rex-resume-rules` か？

Rex 標準の Program Resume は 8 つの AI コーディングエージェント（`claude`, `codex`, `copilot`, `crush`, `gemini`, `opencode`, `pi`, `vibe`）のみ内蔵しています。それ以外の TUI・Dev サーバー・DB シェル・ログ監視ツールをサーバー再起動後に自動復元するには、`resume.trust.<tool>` のフラグ許可リストや `detect = true`、`argv0` が書き換わるコマンド（`npm run dev` や macOS の `Python`）向けの `run` 上書きを手書きする必要があります。

`rex-resume-rules` を入れると、安全かつ最小設定でワークスペース全体の自動復元を整えられます。

- **8 カテゴリ・48 個のセキュリティ監査済みルール** — Pure Lua 5.1・外部依存ゼロ。[Amber](https://github.com/rawnly/amber) / [lazy.rex](https://github.com/TaterDoge/lazy.rex) / 手動 `init.lua` すべてに対応。
- **全セッション横断の復元監査（Audit All Panes）** — 今 Rex サーバーが再起動・クラッシュした場合に「復元されるペイン（`TRUSTED`）」「ブロックされるペイン（`BLOCKED` + `untrusted_reason`）」「未登録ペイン（`UNTRACKED` + 該当プリセット候補）」を一括表示。
- **環境自動検出ウィザード（Suggest Setup）** — 稼働中のペインと `PATH` 上のツールをスキャンし、あなたのマシンに最適化された `setup()` / Amber スニペットを自動生成。
- **CI で自動検証される Safe-by-default 設計** — 全 48 ルールを Lua 5.1 セキュリティ不変条件テストと実物 `rex config check --json` の両方で毎コミット検証。

---

## コマンドパレット & CLI アクション

デフォルト（`actions = true`）で **`Resume Rules`** カテゴリに 4 つのアクションを登録します（子メニューでは `Esc` で 1 つ前に戻れます）。

| アクション | 内部名 | 内容 |
| --- | --- | --- |
| **Resume Rules: Audit All Panes…** | `resume_rules_audit` | **全 Rex セッション・全ペインを横断監査**し、`BLOCKED` / `UNTRACKED`（該当プリセット付き） / `TRUSTED` / `IDLE` を一覧表示。ペインへジャンプ・`untrusted_reason` 解説・プリセット/ドラフト生成が可能 |
| **Resume Rules: Inspect Focused Pane** | `resume_rules_inspect` | フォーカス中ペインの `process` / `program_resume_records` / `pwd` を調べ、ブロック理由の解説とプリセットまたは保守的なドラフト `rex.set(...)` を生成してコピー |
| **Resume Rules: Suggest Setup…** | `resume_rules_suggest` | 稼働中ペイン＋`PATH` 上のインストール済み CLI を自動検出し、最適な `setup()` ブロック・Amber スペックを生成してコピー |
| **Resume Rules: Browse Catalog…** | `resume_rules_catalog` | 全 48 ルールを状態・セキュリティメモ付きで検索し、単体 `rex.set(...)` または `enable` エントリをコピー |

### 非対話 CLI 実行（`rex do`）

```sh
rex do resume_rules_audit json=true      # 全セッションの復元準備度を JSON 出力
rex do resume_rules_suggest json=true    # 検出ツール一覧とおすすめ setup() スニペットを JSON 出力
```

---

## Safe-by-Default セキュリティモデル

`resume.trust.*` は再起動時に自動再実行を許可する allowlist です。すべてのビルトインルールは次の不変条件を [`tests/unit.lua`](tests/unit.lua) で自動検証しています。

- **任意コード実行フラグをデフォルト禁止**：`nvim`/`vim -c`/`--cmd`/`-S`/`-u`、`ssh -o`（`ProxyCommand`）、`mosh --ssh`、`emacs --eval`/`-l`、`psql -c`/`-f`、`mysql`/`mycli -e`、`mongosh --eval`/`-f`、`redis-cli --eval`、`sqlite3 -cmd`/`-init`、`cargo watch -s`/`-x`、`lnav -c`/`-f`、`irb -e`、`ipython -c` 等を一切保持しません。
- **機密環境変数・パスワードフラグをデフォルト禁止**：`PGPASSWORD`、`MYSQL_PWD`、`REDISCLI_AUTH`、`mysql -p`、`redis-cli -a`/`--pass`、`mongosh --password` 等を保持しません。
- **明示的な信頼ディレクトリ境界（`dir`）**：ファイル引数（`rex.match.under(dir)`）やプロジェクトの Dev サーバー・REPL を扱うルールは `requires_dir = true` を必須とし、`dir` 未指定時は安全にスキップします。
- **読み取り専用サブコマンド固定**：`docker_logs` / `kubectl_logs` / `gh_dash` / `gh_run_watch` は読み取り専用サブコマンドのみにマッチし、`exec` / `run` / `apply` / `delete` には絶対マッチしません。

---

## インストール

### AI コーディングエージェントに任せる（Claude Code / Codex / Antigravity）

```text
ken3ypa/rex-resume-rules を ~/.config/rex/init.lua に導入してください。
https://raw.githubusercontent.com/ken3ypa/rex-resume-rules/main/skills/rex-resume-rules/SKILL.md の手順に従い、
`rex config check` を実行したうえで、Rex のリロード前に確認してください。
```

### [Amber](https://github.com/rawnly/amber) を使う場合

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

```sh
amber install ken3ypa/rex-resume-rules
```

### [lazy.rex](https://github.com/TaterDoge/lazy.rex) を使う場合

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

### 手動インストール（`~/.config/rex/init.lua`）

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

```sh
rex config check
rex config reload
```

---

## ルールカタログ（48 ルール）

| カテゴリ | 件数 | 収録ルール |
| --- | :---: | --- |
| `agents` | 1 | `agy`（OSC 7577） |
| `tui` | 11 | `lazygit`, `gitui`, `k9s`, `lazydocker`, `gh_dash`, `tig`, `yazi`, `lf`, `ncdu`, `posting`*, `harlequin`* |
| `monitoring` | 9 | `htop`, `btop`, `bottom`, `tail_log`*, `lnav`*, `docker_logs`, `kubectl_logs`, `stern`, `gh_run_watch` |
| `remote` | 2 | `ssh`, `mosh` |
| `editors` | 5 | `nvim_session`（OSC 7577）, `nvim`*, `vim`*, `helix`*, `emacs`* |
| `dev` | 11 | `npm_dev`*, `pnpm_dev`*, `bun_dev`*, `vite`*, `next_dev`*, `wrangler_dev`*, `cargo_watch`*, `air`*, `rails_server`*, `django_runserver`*, `uvicorn`* |
| `db` | 7 | `psql`, `pgcli`, `mycli`, `mysql`, `mongosh`, `sqlite3`*, `redis_cli` |
| `repl` | 2 | `ipython`*, `irb`* |

<sub>`*` 付きルールは信頼ディレクトリ `dir` の指定が必須です。各ルールの保持フラグ・除外フラグの詳細は [English README](README.md#rule-catalog-48-rules) を参照してください。</sub>

---

## 設定オプション

```lua
require("rex-resume-rules").setup({
  -- `requires_dir = true` なルール向けの既定信頼ディレクトリ
  dir = "~/src",

  -- 有効化するカテゴリプリセット（"all" またはカテゴリ名配列）
  presets = { "tui", "monitoring" },

  -- プリセットに加えて個別有効化するルール
  enable = { "ssh", "nvim_session", "vite", "psql" },

  -- プリセットから除外するルール
  disable = { "tig" },

  -- ルールごとの上書き・フラグ/環境変数の追加・削除（false で削除）
  overrides = {
    ssh = { hosts = { "devbox", "staging" } },
    k9s = {
      flags = {
        ["--headless"] = false,
        ["--logLevel"] = { "keep", values = 1 },
      },
    },
  },

  -- コマンドパレットアクションの登録（デフォルト: true）
  actions = true,

  -- 任意のキーバインド設定: { [action_name] = "<rex key sequence>" }
  keybindings = {},

  -- 未知ルール名や `dir` 不足時にエラーで止めるか（デフォルト: false）
  strict = false,
})
```

---

## 開発・テスト

```sh
# Lua 5.1 単体テスト + セキュリティ不変条件検証 + 実物 `rex config check --json`
./tests/run.sh
```

導入・監査用のエージェントスキルは [`skills/rex-resume-rules/SKILL.md`](skills/rex-resume-rules/SKILL.md) に同梱しています。

## コントリビューション・セキュリティ

- 新しいルールの追加 PR は歓迎です。詳細は [CONTRIBUTING.md](CONTRIBUTING.md) と [CHANGELOG.md](CHANGELOG.md) を参照してください。
- ルールのセキュリティ上の問題は [SECURITY.md](SECURITY.md) に従い非公開で報告してください。

## ライセンス

MIT
