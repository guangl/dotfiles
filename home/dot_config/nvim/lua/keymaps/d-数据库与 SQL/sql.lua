-- 空格 d 分组。连接和查询窗口交给 Grip。执行只面向选区，格式化则按当前模式选择全文或选区。
local actions = require("database.actions")
return {
  { "c", "<cmd>GripConnect<cr>", desc = "选择数据库连接" },
  { "q", "<cmd>GripQuery<cr>", desc = "打开 Grip 查询窗口" },
  { "p", function() require("database.dm_bind").choose() end, desc = "选择 SQL 参数 Buffer" },
  { "r", actions.run_selection, mode = "x", desc = "用 Grip 执行选中 SQL" },
  { "n", actions.new, desc = "新建 SQL 标签" },
  { "f", function() actions.format(false) end, desc = "格式化 SQL" },
  { "f", function() actions.format(true) end, mode = "x", desc = "格式化选中 SQL" },
}
