-- Tombi 通过 lsp 子命令启动。末尾的包名用于工具安装，和服务启动参数分开维护。
return "tombi", {
  cmd = { "tombi", "lsp" },
  filetypes = { "toml" },
}, "tombi"
