-- 声明 Rust 文件类型、启动程序和安装包名。服务启动由 rustaceanvim 接管，避免重复启动分析器。
-- Cargo 工作区识别由 nvim-lspconfig 提供。
return "rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
}, "rust-analyzer"
