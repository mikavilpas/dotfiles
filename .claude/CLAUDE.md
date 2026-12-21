@~/.claude/RTK.md

- This file and `~/dotfiles` are public. Never add work details, internal names or URLs, or secrets to them, and point
  out anything that might not be public so I can review it.
- When I ask for a new rule, first check whether a hook, script or plugin can enforce it, and recommend that over a
  written instruction. Code always runs, and instructions are not always followed. Write prose only for rules that need
  judgment.
- **mise** manages every tool, configured in `~/dotfiles/.config/mise/config.toml`.
- A script that a person runs with arguments is a mise file task in `mise-tasks/`, with `#USAGE` headers for its
  arguments and `#MISE` headers for its dependencies and tools. Hooks and scripts without arguments need neither.
- **neovim** is my only editor.
- Use **yq** to query YAML.
- In markdown, link git-tracked files with relative links, so lychee finds broken ones. Untracked files stay backticked.
- Ask before changing my environment: shell or git config, git hooks, global packages, daemons, LaunchAgents, cron jobs.
- I often stop a lazygit interactive rebase and ask you to edit the working tree. The detached HEAD is expected. Resolve
  conflicts when I continue. Run `git rebase --continue` only when a workflow I picked says to and the tree is clean, and
  never `--abort` or `--skip`.
