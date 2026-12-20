---@module "render-markdown"
---@module "lazy"

---@type LazySpec
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = function(_, formats)
      return vim.list_extend(formats, { "gitcommit" })
    end,
    ---@type render.md.Config
    ---@diagnostic disable-next-line: missing-fields
    opts = {
      file_types = { "gitcommit", "markdown" },
      ---@diagnostic disable-next-line: missing-fields
      completions = {
        lsp = { enabled = true },
      },
      ---@diagnostic disable-next-line: missing-fields
      latex = {
        enabled = false,
      },
    },
    config = function()
      -- https://github.com/MeanderingProgrammer/render-markdown.nvim/issues/141
      require("luasnip").filetype_extend("gitcommit", { "markdown" })
    end,
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      ---@type table<string, vim.lsp.Config>
      servers = {
        -- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/rumdl.lua
        -- https://github.com/rvben/rumdl/blob/main/docs/lsp.md
        rumdl = {
          -- this is installed with mise, so don't install another one via mason
          -- https://www.lazyvim.org/plugins/lsp#nvim-lspconfig
          mason = false,
        },
      },
    },
  },

  {
    -- rumdl implements the markdownlint rules and reads markdownlint configs,
    -- so the markdownlint-cli2 linter from the LazyVim extra only duplicates
    -- its diagnostics. A function is needed because a table would be merged
    -- into the extra's list instead of replacing it.
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      opts.linters_by_ft.markdown = {}
    end,
  },
}
