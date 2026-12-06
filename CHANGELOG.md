# Changelog

All notable changes to `rex-resume-rules` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-06

### Added
- **Workspace-wide recovery audit**: `Resume Rules: Audit All Panes…` (`resume_rules_audit`) scans every Rex session and pane to classify `TRUSTED`, `BLOCKED` (with `untrusted_reason`), `UNTRACKED` (with matching presets), and `IDLE` panes, plus non-interactive `rex do resume_rules_audit json=true`.
- **Automatic setup wizard**: `Resume Rules: Suggest Setup…` (`resume_rules_suggest`) detects running pane programs and installed CLI tools in `PATH`, generating ready-to-paste `setup()` and Amber snippets (plus `rex do resume_rules_suggest json=true`).
- **16 new security-audited rules** (48 total across 8 categories): `vite`, `next_dev`, `wrangler_dev`, `uvicorn`, `air`, `kubectl_logs`, `stern`, `gh_run_watch`, `lnav`, `gitui`, `posting`, `harlequin`, `vim`, `mycli`, `mysql`, and `mongosh`.
- Automated security-invariant test suite verifying that no built-in rule keeps dangerous execution flags or credential env vars by default.
- Optional `keybindings` map in `setup()` and `Escape`-to-go-back submenu navigation in Audit and Catalog pickers.
- Bundled agent skill at `skills/rex-resume-rules/SKILL.md`, demo GIF, and SHA-pinned GitHub Actions (`ci`, `actionlint`, `zizmor`, `release`, Dependabot).

### Fixed
- macOS `pbcopy` UTF-8 locale environment override (`LC_CTYPE=UTF-8`, `LANG=en_US.UTF-8`) so non-ASCII snippets are not dropped under `launchd`.
- Corrected Amber `amber.setup({ plugins = { ... } })` documentation syntax.

## [0.1.0] - 2026-12-05

### Added
- Initial release with 32 curated `resume.trust` rules across 8 categories, `Resume Rules: Inspect Focused Pane`, and `Resume Rules: Browse Catalog…`.
