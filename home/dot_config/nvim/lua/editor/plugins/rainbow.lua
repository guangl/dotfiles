-- 按嵌套层次着色括号。日志与大文件不做这项语法分析。
return {
  "HiPhish/rainbow-delimiters.nvim",
  event = "FileType",
  submodules = false,
  init = function()
    vim.g.rainbow_delimiters = { blacklist = { "bigfile", "log" } }
  end,
}
