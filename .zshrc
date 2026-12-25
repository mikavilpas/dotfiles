# Minimal on purpose: the interactive shell is fish. zsh still runs for tools
# such as Claude Code's Bash tool, which read this file for their environment,
# so it only sets up the environment and loads nothing interactive.

export SSH_AUTH_SOCK=/Users/mikavilpas/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh

export PATH=$HOME/bin:/opt/homebrew/bin:/opt/homebrew/sbin:$HOME/go/bin:/usr/local/bin:"$HOME/Library/Application Support/bob/nvim-bin":$PATH:$HOME/.luarocks/bin:$HOME/Library/Android/sdk/platform-tools

# https://typicode.github.io/husky/how-to.html#for-multiple-commands
export HUSKY=0

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# change the default config directory on osx from ~/Library/Application Support/
export XDG_CONFIG_HOME="$HOME/.config"

export EDITOR='nvim'

setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups

eval "$(mise activate zsh)"
