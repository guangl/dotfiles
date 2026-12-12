-- 只通过显式跳转命令启用 Flash，保留原生字符查找和搜索的行为。
return {
  "folke/flash.nvim",

  lazy = true,

  opts = {
    modes = {
      char = { enabled = false },
      search = { enabled = false },
    },
  },
}
