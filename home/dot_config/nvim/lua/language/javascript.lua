-- 采用 nvim-lspconfig 的项目识别和项目内 TypeScript 版本选择。
return "ts_ls", {
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
}, "typescript-language-server"
