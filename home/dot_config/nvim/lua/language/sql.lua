-- 数据库连接可在 sqls 自己的配置文件中设置。
return "sqls", {
  cmd = { "sqls" },
  filetypes = { "sql", "mysql" },
  root_markers = { "config.yml", ".git" },
}, "sqls"
