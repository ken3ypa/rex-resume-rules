## Summary

<!-- Briefly describe what this PR changes and why. -->

## Changes

-

## Security & Verification Checklist

- [ ] No arbitrary code-execution flags (`-c`, `-e`, `--eval`, `-o ProxyCommand`, etc.) or credential env vars (`PGPASSWORD`, `MYSQL_PWD`, `REDISCLI_AUTH`, etc.) are kept by default
- [ ] Rules accepting file paths or project scripts set `requires_dir = true`
- [ ] `./tests/run.sh` passes locally (Lua 5.1 unit tests + security invariants + `rex config check --json`)
- [ ] Updated `README.md` / `CHANGELOG.md` (if user-facing)
