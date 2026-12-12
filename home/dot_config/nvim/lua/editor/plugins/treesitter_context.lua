-- 顶部上下文最多占三行，窗口高度不足十四行时隐藏，为正文保留空间。
return {
  "nvim-treesitter/nvim-treesitter-context",
  event = { "BufReadPost", "BufNewFile" },
  opts = {
    max_lines = 3,
    min_window_height = 14,
    multiline_threshold = 1,
    on_attach = function(buf)
      local bo = vim.bo[buf]
      return bo.buftype == "" and bo.filetype ~= "bigfile" and bo.filetype ~= "log"
    end,
  },
}
