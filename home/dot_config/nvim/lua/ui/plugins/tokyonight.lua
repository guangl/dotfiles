-- 使用较高的加载优先级先应用主题，状态栏和标签栏随后可读取主题的高亮颜色。
return {
  "folke/tokyonight.nvim",
  lazy = false,
  priority = 1000,
  config = function()
    vim.cmd.colorscheme("tokyonight")
  end,
}
