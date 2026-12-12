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
