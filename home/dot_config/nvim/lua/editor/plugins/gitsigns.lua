-- 读文件前准备 Git 行标记，挂载时跳过日志和大文件，避免对这些缓冲区计算行差异。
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
