-- 解析器安装到独立的 treesitter-personal 目录。插件更新时执行 TSUpdate，具体语言由工具模块按需处理。
return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  opts = { install_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "treesitter-personal") },
  config = function(_, opts) require("language.tools.treesitter").setup(opts) end,
}
