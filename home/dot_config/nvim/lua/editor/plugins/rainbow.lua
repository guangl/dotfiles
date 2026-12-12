return {
  "HiPhish/rainbow-delimiters.nvim",
  submodules = false,
  init = function()
    vim.g.rainbow_delimiters = { blacklist = { "bigfile", "log" } }
  end,
}
