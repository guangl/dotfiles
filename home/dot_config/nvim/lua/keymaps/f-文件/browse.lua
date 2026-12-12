-- 空格 f 分组。区分从工作目录开始浏览和定位当前文件，两个操作都使用 Yazi。
return {
  { "d", "<cmd>Yazi cwd<cr>", desc = "浏览工作目录" },
  { "y", "<cmd>Yazi<cr>", desc = "在 Yazi 中定位当前文件" },
}
