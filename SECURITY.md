# Security Policy

## Reporting a Vulnerability

`rex-resume-rules` registers `resume.trust.*` allowlists that permit Rex to automatically restart programs when restoring a session. If you discover a rule that permits arbitrary code execution, flag injection, path traversal outside `dir`, or credential/secret leakage, please do **not** open a public GitHub issue.

Instead, report it privately via [GitHub Security Advisories](https://github.com/ken3ypa/rex-resume-rules/security/advisories/new).

Please include:

- The affected rule name and exact launch command / arguments / environment variables.
- How the rule can be abused during session restore.
- Your Rex version and OS environment.
