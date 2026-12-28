---@module "lazy"
---@type LazySpec
return {
  "mikavilpas/my-nvim-micro-plugins.nvim",
  -- dir = "~/git/mikavilpas/my-nvim-micro-plugins.nvim/",
  version = "*",
  opts = {},
  keys = {
    {
      "<c-w><c-r>",
      mode = { "n" },
      function()
        require("my-nvim-micro-plugins.rotate").rotate_window()
      end,
    },
  },
}
