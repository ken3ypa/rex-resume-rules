# Contributing to `rex-resume-rules`

Contributions and new curated rules are very welcome!

## Adding a Rule

Each rule is a single self-contained Lua 5.1 module in `lua/rex-resume-rules/rules/<name>.lua`:

1. Name the rule without dots (`my_tool`, not `my.tool`).
2. Follow the **safe-by-default** threat model:
   - Never keep arbitrary code-execution flags (`-c`, `-e`, `--eval`, `-o ProxyCommand`, `-x`, `--cmd`, `-init`, etc.) by default.
   - Never keep secret/credential environment variables (`PGPASSWORD`, `MYSQL_PWD`, `REDISCLI_AUTH`, etc.).
   - Set `requires_dir = true` for any rule that accepts file paths (use `ctx.match.under(dir)`) or runs project scripts/dev servers.
3. Register the rule name in `lua/rex-resume-rules/catalog.lua`.
4. Run the full test suite (which enforces security invariants and validates all rules against the real `rex config check --json` binary):

```sh
./tests/run.sh
```
