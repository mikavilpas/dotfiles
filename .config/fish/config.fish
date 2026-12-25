# https://fishshell.com/docs/current/tutorial.html

set -g fish_greeting ''
export XDG_CONFIG_HOME="$HOME/.config"
export FZF_DEFAULT_OPTS="--color=fg:#cad3f5,bg:#24273a,hl:#f5a97f:bold,fg+:#cad3f5,bg+:#494d64,hl+:#f5a97f:bold,spinner:#a6da95,info:#c6a0f6,prompt:#8aadf4,pointer:#ed8796,marker:#ee99a0,header:#8bd5ca,border:#6e738d"
set -x SSH_AUTH_SOCK /Users/mikavilpas/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh

# LS_COLORS (catppuccin-macchiato) is stored as a fish universal variable in
# fish_variables. Regenerate with:
# set -Ux LS_COLORS "$(vivid generate catppuccin-macchiato)"
#
# https://github.com/sharkdp/vivid

# https://typicode.github.io/husky/how-to.html#for-multiple-commands
export HUSKY=0
export EDITOR=nvim

# ~/.npmrc references my work ${ARTIFACTORY_NPM_TOKEN}. pnpm warns "Failed to
# replace env in config" on every invocation when it is unset, including in
# personal projects that never touch that registry. Define it as a dummy value
# to avoid the warning in non-work projects.
export ARTIFACTORY_NPM_TOKEN="dummy"

# colorize man pages with bat
# https://github.com/sharkdp/bat?tab=readme-ov-file#man
set --global --export MANPAGER "sh -c 'col -bx | bat -l man -p'"

fish_add_path $HOME/bin
fish_add_path "$HOME/Library/Application Support/bob/nvim-bin"
fish_add_path /opt/homebrew/bin
fish_add_path $HOME/go/bin/
fish_add_path $HOME/.luarocks/bin
fish_add_path $HOME/.cargo/bin
# mise manages its own version (aqua:jdx/mise) - add its binary to PATH
# early so `mise activate fish` below can find it
fish_add_path ~/.local/share/mise/installs/aqua-jdx-mise/latest/mise/bin

set --global --export MISE_GITHUB_CREDENTIAL_COMMAND "gh auth token --hostname github.com"
fish_add_path $HOME/.local/share/nvim/mason/bin

# activate the lazy loadable completions for some of my own tools
set --append fish_function_path ~/.config/fish/mika

# skip everything in CI because initialization will fail if all the required
# applications are not installed. They take a long time to install, and I don't
# have e2e tests for them anyway.
if status is-interactive && test -z "$CI"
    fish_vi_key_bindings
    mise activate fish | source

    # Commands to run in interactive sessions can go here
    #
    atuin init fish | source
    starship init fish | source
    zoxide init fish | source
    # zoxide defines `zi` as an alias, so wrap it here to name the Rex session
    # after the project that was jumped to
    function zi --wraps __zoxide_zi
        __zoxide_zi $argv; or return
        __rex_name_session
    end
    fzf --fish | source

    abbr --add -- n nvim
    abbr --add -- j zi
    # `--position anywhere` so it still expands after `f` (see below), which
    # puts it in argument position rather than command position. Safe for `dc`
    # because it is not a word that shows up as a literal argument.
    abbr --add --position anywhere -- dc "docker compose"
    abbr --add -- lg lazygit
    abbr --add -- - 'cd -'
    abbr --add -- ... 'cd ../../'
    abbr --add -- top btm
    abbr --add -- parallel rust-parallel
    abbr --add -- mi 'mise install'

    # Run a command with the secrets fnox resolves for the current directory,
    # e.g. `f npm ci` in a Barona repo. Only real binaries work: fnox execs the
    # command directly, so fish functions and aliases are invisible to it.
    abbr --add -- f "fnox exec --"
    abbr --add -- ni "npm install"

    # https://github.com/catppuccin/fish
    fish_config theme choose catppuccin-macchiato

    # A modern, maintained replacement for ls
    # https://github.com/eza-community/eza
    abbr --add -- l "eza --oneline --all --long --no-user --icons=auto --no-permissions --time-style=long-iso"

    # save last command's exit status before prompt hooks overwrite it
    function __save_last_status --on-event fish_postexec
        # cannot be lazy loaded - needs to be registered eagerly
        set -g __last_cmd_status $status
    end

    # pipe to this guy to colorize the output stream! 🪄
    # ya sub cd,hover | batrs
    abbr -a batrs 'bat --paging=never --language=rs --decorations=never'
end
