---
name: rex-resume-rules
description: Install, configure, audit, and troubleshoot rex-resume-rules (curated Program Resume / resume.trust rule packs) for the Rex terminal workspace.
---

# rex-resume-rules

Install and configure `ken3ypa/rex-resume-rules` in Rex (`~/.config/rex/init.lua`).

## Install

Prefer the plugin manager the user already uses in `~/.config/rex/init.lua`:

- **Amber**: add `{ "ken3ypa/rex-resume-rules", opts = { dir = "~/src", presets = { "tui", "monitoring" }, enable = { ... } } }` inside `amber.setup({ plugins = { ... } })`, then run `amber install ken3ypa/rex-resume-rules`.
- **lazy.rex**: add `{ "ken3ypa/rex-resume-rules", opts = { ... } }` to the plugin spec table.
- **Manual**: clone to `~/.config/rex/plugins/rex-resume-rules`, prepend `lua/?.lua` and `lua/?/init.lua` to `package.path`, and call `require("rex-resume-rules").setup({ ... })`.

## Verify & Audit

After editing `~/.config/rex/init.lua`:

```sh
rex config check
rex config reload
```

To inspect which currently open Rex panes will survive a server restart:

```sh
rex do resume_rules_audit json=true
```

To generate a tailored `setup()` block from the tools installed on this machine:

```sh
rex do resume_rules_suggest json=true
```
