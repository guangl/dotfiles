-- 空格 w 分组。关闭当前分屏、只保留当前窗口和退出整个编辑器的影响范围不同。
return {
  { "x", "<cmd>close<cr>", desc = "关闭当前窗口" },
  { "o", "<cmd>only<cr>", desc = "关闭其他窗口" },
  { "a", "<cmd>confirm qall<cr>", desc = "关闭所有窗口并退出" },
}
