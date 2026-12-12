return {
  "kevinhwang91/nvim-ufo",
  dependencies = { "kevinhwang91/promise-async" },
  init = function()
    vim.opt.foldlevel = 99
    vim.opt.foldlevelstart = 99
  end,
  opts = {
    provider_selector = function(_, ft, bt)
      if bt ~= "" or ft == "bigfile" or ft == "log" then return "" end
      return { "treesitter", "indent" }
    end,
  },
}
