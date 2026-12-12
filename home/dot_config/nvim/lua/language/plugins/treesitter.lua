return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  opts = { install_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "treesitter-personal") },
  config = function(_, opts) require("language.tools.treesitter").setup(opts) end,
}
