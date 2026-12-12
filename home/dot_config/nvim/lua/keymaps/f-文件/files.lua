-- 空格 f 分组。文件创建、写入和路径查看共用文件分组，保存时仍会经过编码和格式化检查。
return {
  { "n", "<cmd>NewFile<cr>", desc = "新建文件" },
  { "w", "<cmd>write<cr>", desc = "保存当前文件" },
  { "p", "<cmd>echo expand('%:p')<cr>", desc = "查看完整路径" },
}
