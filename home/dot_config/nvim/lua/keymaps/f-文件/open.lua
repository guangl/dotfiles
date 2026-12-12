local snacks = require("snacks")
return {
  { "r", "<cmd>RecentFiles<cr>", desc = "打开最近文件" },
  { "b", function() snacks.picker.buffers() end, desc = "切换已打开的文件" },
}
