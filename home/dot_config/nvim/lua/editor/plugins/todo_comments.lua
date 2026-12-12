return {
  "folke/todo-comments.nvim",
  dependencies = { "nvim-lua/plenary.nvim" },
  opts = {
    signs = false,
    highlight = { exclude = { "bigfile", "log", "grug-far" } },
  },
}
