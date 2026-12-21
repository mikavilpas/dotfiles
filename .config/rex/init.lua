-- Migrated from iTerm2 (profile "Default", Keyboard Map): hex code keys that
-- send one control character.
rex.bind("ctrl+2", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+3", "pane.send_key", { key = "esc" })
rex.bind("ctrl+4", "pane.send_key", { key = "ctrl+\\" })
rex.bind("ctrl+5", "pane.send_key", { key = "ctrl+]" })
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
rex.bind("ctrl+7", "pane.send_key", { key = "ctrl+shift+-" })
rex.bind("ctrl+8", "pane.send_key", { key = "backspace" })
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" })
rex.bind("cmd+b", "client.sidebar.toggle", { key = "cmd+b" })

-- Letter hints over the URLs, paths and hashes on the screen: a hint copies its
-- text, shift and the hint pastes it, and ctrl and the hint opens it. Neovim's
-- lazy.nvim installs and builds the plugin (see nvim/lua/plugins/rex.lua), so
-- a machine without it yet skips it.
local fingers_dir = os.getenv("HOME") .. "/.local/share/nvim/lazy/rex-fingers"
if io.open(fingers_dir .. "/bin/rex-fingers") then
  dofile(fingers_dir .. "/lua/rex-fingers/init.lua").setup({
    -- A wrapper of the program that adds the hint kind "word"; see the file.
    binary = os.getenv("HOME") .. "/.config/rex/rex-fingers-words",
    -- The default keys are alt+f and alt+shift+f, and alt+f moves a word
    -- forward in the shell.
    key = false,
    window_key = false,
    -- Colors of the theme, without the default boxes of bright color: pink
    -- hint letters, and the match in soft gray-blue.
    hint_style = "fg=magenta,bold",
    highlight_style = "fg=white",
  })

  -- Only URLs, also the URL of a markdown link.
  rex.bind("cmd+a>o", "rex_fingers", { patterns = "url,markdown-url" })
  -- Paths with their line and column, and any word.
  rex.bind("cmd+a>y", "rex_fingers", { patterns = "path,file-line,word" })
end

-- Copies the focused pane's ID. Pasted into a prompt, it shows Claude Code what
-- the pane shows, through the show-rex-blocks hook of the personal-hooks plugin.
rex.bind("cmd+a>l", "pane.copy_id")

-- Rex has no Catppuccin theme of its own. This action imports the theme file
-- of catppuccin-rex, which lazy.nvim installs, and a machine needs it once
-- before "Apply My Settings" can select the theme. Each run imports another
-- copy.
rex.action({
  name = "use_catppuccin_macchiato",
  title = "Use Catppuccin Macchiato Theme",
  run = function()
    rex.client.queue("client.theme.import", {
      path = os.getenv("HOME")
        .. "/.local/share/nvim/lazy/catppuccin-rex/themes/Catppuccin Macchiato",
    })
  end,
})

-- Rex keeps its app settings in macOS defaults, and rex.set does not reach
-- them yet. Every setting has a client.setting.* action, so this list is the
-- source of the settings, and the "Apply My Settings" action sets each one.
-- A change made in Settings is not written back here.
local SETTINGS = {
  -- The light theme slot only accepts light themes, and Catppuccin Macchiato
  -- is dark, so this applies while macOS is in dark mode.
  { "client.setting.themes.dark.palette", { value = "Catppuccin Macchiato" } },
  {
    "client.setting.terminal.typography.font",
    { value = "DejaVuSansM Nerd Font" },
  },
  { "client.setting.terminal.typography.size", { value = 18 } },
  {
    "client.setting.terminal.advanced_fonts.character_spacing",
    { value = "-1" },
  },
  -- Smoothing draws every letter with a thicker stroke.
  { "client.setting.terminal.advanced_fonts.smoothing", { value = false } },
  { "client.setting.terminal.cursor.shaders", { value = true } },
  { "client.setting.terminal.cursor.shader", { value = "comet" } },
  {
    "client.setting.terminal.shell.command",
    {
      value = "/Users/mikavilpas/.local/share/mise/installs/aqua-fish-shell-fish-shell/latest/fish.pkg/Payload/usr/local/bin/fish -l",
    },
  },
}

rex.action({
  name = "apply_settings",
  title = "Apply My Settings",
  description = "Sets the app settings listed in init.lua.",
  run = function()
    for _, setting in ipairs(SETTINGS) do
      rex.client.queue(setting[1], setting[2])
    end
  end,
})
