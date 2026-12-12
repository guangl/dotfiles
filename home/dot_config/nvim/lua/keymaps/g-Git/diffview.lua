-- 空格 g 分组。在独立差异视图中比较版本，文件历史入口把范围限制到当前文件。
return {
  { "d", "<cmd>DiffviewOpen<cr>", desc = "插件 Git 差异" },
  { "c", "<cmd>DiffviewClose<cr>", desc = "关闭差异视图" },
  { "l", "<cmd>DiffviewFileHistory %<cr>", desc = "查看文件历史差异" },
}
