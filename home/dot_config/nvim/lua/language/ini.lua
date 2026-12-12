-- 将 INI 文件交给 dprint。随配置提供的插件声明在同级 dprint-ini 目录中。
-- 仅为普通 INI 启用 dprint；优先使用项目配置。
return "dprint_ini", {
  cmd = { "dprint", "lsp" },
  cmd_env = { DPRINT_CONFIG_DIR = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "language", "dprint-ini") },
  filetypes = { "dosini" },
  root_markers = { "dprint.json", "dprint.jsonc", ".git" },
  init_options = { useGlobalConfig = true },
}, "dprint"
