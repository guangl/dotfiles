-- JavaScript、TypeScript 及其 JSX 变体共用 ts_ls，扩展支持范围时在 filetypes 中增补类型。
-- 采用 nvim-lspconfig 的项目识别和项目内 TypeScript 版本选择。
return "ts_ls", {
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
}, "typescript-language-server"
