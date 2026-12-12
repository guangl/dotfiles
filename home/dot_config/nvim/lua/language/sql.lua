-- sqls 为普通 SQL 和 MySQL 文件提供语言服务。项目根目录按配置文件或 Git 标记识别。
-- 数据库连接可在 sqls 自己的配置文件中设置。
return "sqls", {
  cmd = { "sqls" },
  filetypes = { "sql", "mysql" },
  root_markers = { "config.yml", ".git" },
}, "sqls"
