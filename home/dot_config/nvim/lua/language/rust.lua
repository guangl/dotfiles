-- Cargo 工作区识别由 nvim-lspconfig 提供。
return "rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
}, "rust-analyzer"
