# mika

A personal CLI tool for working with various things, including Git, GitHub PRs, and GitLab MRs.

## Installation

Install with [mise](https://mise.jdx.dev/):

```toml
# .config/mise/config.toml
[tool_alias]
mika = "github:mikavilpas/dotfiles"

[tools]
mika = "3.0.0" # or "latest"

# mise runs this at the first Tab (no shell, in a temp dir) and caches the
# script per mika version. Needs settings.experimental at the time of writing.
[completions]
mika = "mika completions {shell}"
```

Run `mika --help` or `mika <command> --help` for details.
