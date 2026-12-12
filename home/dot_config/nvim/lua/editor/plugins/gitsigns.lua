return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    on_attach = function(buf)
      local ft = vim.bo[buf].filetype
      return ft ~= "bigfile" and ft ~= "log"
    end,
  },
}
