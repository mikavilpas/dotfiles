---@module "lazy"
---@type LazySpec
return {
  {
    -- NOTE the defaults for LazyVim are here https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/plugins/treesitter.lua

    "nvim-treesitter/nvim-treesitter",
    init = function()
      -- jsonc was dropped from nvim-treesitter main branch; reuse the json
      -- parser so jsonc filetype still gets highlighting
      vim.treesitter.language.register("json", "jsonc")

      -- neovim detects ~/.aws/config and similar files as confini, which has
      -- no parser of its own. The ini parser highlights it.
      vim.treesitter.language.register("ini", "confini")

      -- Restricts the injections in after/queries/toml/injections.scm to mise
      -- config files, so `run = "..."` in other TOML files stays plain.
      -- https://mise.jdx.dev/mise-cookbook/neovim.html
      require("vim.treesitter.query").add_predicate("is-mise?", function(_, _, bufnr, _)
        local filepath = vim.fs.normalize(vim.api.nvim_buf_get_name(tonumber(bufnr) or 0))
        local filename = vim.fn.fnamemodify(filepath, ":t")
        return filename:match("^%.?mise.*%.toml$") ~= nil
          or filepath:match("/%.?mise/config%.toml$") ~= nil
          or filepath:match("/%.?mise/config%.local%.toml$") ~= nil
          or filepath:match("/%.?mise/config%.[^/]+%.toml$") ~= nil
          or filepath:match("/%.config/mise/mise%.toml$") ~= nil
          or filepath:match("/%.config/mise/mise%.local%.toml$") ~= nil
          or filepath:match("/%.?mise/conf%.d/[^/]+%.toml$") ~= nil
      end, { force = true, all = false })
    end,
    ---@type TSConfig
    ---@diagnostic disable-next-line: missing-fields
    opts = {
      -- add more treesitter parsers
      ensure_installed = {
        "bash",
        "css",
        "fish",
        "html",
        "ini",
        "javascript",
        "json",
        "just",
        "kdl", -- mise `#USAGE` comments
        "lua",
        "make",
        "markdown",
        "markdown_inline",
        "mermaid",
        "query",
        "regex",
        "scheme",
        "scss",
        "sql",
        "tsx",
        "typescript",
        "yaml",
      },

      autotag = {
        enable = true,
      },
    },
  },

  {
    "mikavilpas/incr.nvim",
    version = "*",
    opts = {
      incr_key = "<C-space>",
      decr_key = "<backspace>",
    },
  },

  {
    "nvim-treesitter/nvim-treesitter-context",
    opts = {
      mode = "topline", -- Line used to calculate context. Choices: 'cursor', 'topline'
    },
  },
}
