return {
  "nvim-treesitter/nvim-treesitter-textobjects",
  branch = "main",
  lazy = false,
  opts = { select = { lookahead = true } },
  config = function(_, opts)
    require("nvim-treesitter-textobjects").setup(opts)
    require("editor.textobjects").setup()
  end,
}
