-- 提供各语言的服务默认配置，实际启用与按需安装由 language/tools/lsp.lua 统一调度。
return {
  "neovim/nvim-lspconfig",
  dependencies = { "mason-org/mason.nvim" },

  config = function() require("language.tools.lsp").setup() end,
}
