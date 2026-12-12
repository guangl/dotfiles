-- 空格 f 分组。最近文件来自打开历史，缓冲区列表只用于切换当前会话里已经打开的内容。
local snacks = require("snacks")
return {
  { "r", "<cmd>RecentFiles<cr>", desc = "打开最近文件" },
  { "b", function() snacks.picker.buffers() end, desc = "切换已打开的文件" },
}
