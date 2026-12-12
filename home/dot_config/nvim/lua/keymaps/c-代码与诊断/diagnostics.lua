-- 空格 c 分组。区分光标所在行的提示和整个文件的问题列表，项目范围的诊断入口在 navigation.lua。
return {
  {
    "d",
    function() vim.diagnostic.open_float({ scope = "line" }) end,
    desc = "查看本行问题",
  },
  {
    "l",
    function() vim.diagnostic.setloclist() end,
    desc = "列出当前文件的问题",
  },
}
