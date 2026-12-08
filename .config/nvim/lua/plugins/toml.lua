---@module "lazy"
---@type LazySpec
return {
  "neovim/nvim-lspconfig",
  init = function()
    -- The tombi and mise language servers send a semantic token for every TOML
    -- string. Its priority (125) beats treesitter's (100), which hides the
    -- injected shell highlighting in `run` and `postinstall` scripts (see
    -- after/queries/toml/injections.scm). Treesitter highlights TOML well, so
    -- turn semantic tokens off for TOML buffers.
    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup("toml-no-semantic-tokens", {}),
      callback = function(args)
        if vim.bo[args.buf].filetype == "toml" then
          vim.lsp.semantic_tokens.enable(false, { bufnr = args.buf })
        end
      end,
    })
  end,
  opts = {
    servers = {
      taplo = { enabled = false },
      tombi = {
        mason = false,
        ---@type lspconfig.settings.tombi
        settings = {
          tombi = {
            lsp = { formatting = { enabled = false } },
            lint = { rules = { ["tables-out-of-order"] = "off" } },
          },
        },
      },
    },
  },
}
