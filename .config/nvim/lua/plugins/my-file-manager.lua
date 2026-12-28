---@module "lazy"
---@module "yazi"

---@type LazySpec
return {
  {
    "mikavilpas/yazi.nvim",
    version = "*",
    -- dir = "~/git/mikavilpas/yazi.nvim/",
    event = "UiEnter",
    keys = {
      { "<up>", "<cmd>Yazi<cr>", desc = "Open yazi" },
      { "<s-up>", "<cmd>Yazi cwd<cr>", desc = "Open yazi in cwd" },
      { "<c-up>", "<cmd>Yazi toggle<cr>", desc = "Open yazi with the last hovered file" },
    },
    ---@type YaziConfig
    opts = {
      open_multiple_tabs = true,
      open_for_directories = true,
      keymaps = {
        cycle_open_buffers = false,
        open_and_pick_window = false,
      },
      floating_window_scaling_factor = {
        width = 0.95,
        height = 0.95,
      },
      -- log_level = vim.log.levels.DEBUG,
      integrations = {
        grep_in_directory = "snacks.picker",
        grep_in_selected_files = "snacks.picker",
        picker_add_copy_relative_path_action = "snacks.picker",
      },
      future_features = {
        yazi_plugin_keymaps = {
          open_file_in_vertical_split = "<c-v>",
          open_file_in_horizontal_split = "<c-x>",
          open_file_in_tab = "<c-t>",
          cycle_open_buffers = "<tab>",
          grep_in_directory = "<c-s>",
          replace_in_directory = "<c-g>",
          send_to_quickfix_list = "<c-q>",
        },
      },
    },
    init = function()
      -- More details: https://github.com/mikavilpas/yazi.nvim/issues/802
      vim.g.loaded_netrwPlugin = 1
    end,
    build = function(plugin)
      require("yazi.plugin").build_plugin(plugin, {
        name = "nvim.yazi",
        sub_dir = "yazi-plugin/nvim.yazi",
      })
    end,
  },
  {
    name = "easyjump.yazi",
    url = "https://github.com/mikavilpas/easyjump.yazi",
    version = "*",
    lazy = true,
    build = function(plugin)
      require("yazi.plugin").build_plugin(plugin, { sub_dir = "easyjump.yazi" })
    end,
  },
  {
    "Rolv-Apneseth/starship.yazi",
    lazy = true,
    build = function(plugin)
      require("yazi.plugin").build_plugin(plugin)
    end,
  },
  {
    "yazi-rs/flavors",
    name = "yazi-flavor-catppuccin-macchiato",
    lazy = true,
    build = function(spec)
      require("yazi.plugin").build_flavor(spec, { sub_dir = "catppuccin-macchiato.yazi" })
    end,
  },
  {
    -- https://github.com/yazi-rs/plugins
    "yazi-rs/plugins",
    name = "yazi-rs-plugins",
    lazy = true,
    build = function(plugin)
      require("yazi.plugin").build_plugin(plugin, { sub_dir = "git.yazi" })
      require("yazi.plugin").build_plugin(plugin, { sub_dir = "visual-pivot.yazi" })
      require("yazi.plugin").build_plugin(plugin, { sub_dir = "vcs-files.yazi" })
    end,
  },
  {
    "ndtoan96/ouch.yazi",
    lazy = true,
    build = function(plugin)
      require("yazi.plugin").build_plugin(plugin)
    end,
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    opts = {
      -- ../../../../../.local/share/nvim/lazy/neo-tree.nvim/lua/neo-tree/defaults.lua
      sources = {
        "filesystem",
      },
      mappings = {
        ["<cr>"] = { "open", config = { expand_nested_files = true } }, -- expand nested file takes precedence
      },
      filesystem = {
        filtered_items = {
          hide_dotfiles = false,
        },
        hijack_netrw_behavior = "disabled",
      },
      follow_current_file = { enabled = true },
    },
  },
}
