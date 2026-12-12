return {
  "neovim/nvim-lspconfig",
  dependencies = { "mason-org/mason.nvim" },

  config = function() require("language.tools.lsp").setup() end,
}
