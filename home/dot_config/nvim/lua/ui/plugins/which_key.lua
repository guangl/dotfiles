-- 按下前缀后等待 200 毫秒再显示菜单。分组文字来自快捷键目录，按键本身由配置模块注册。
return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    preset = "modern",
    delay = 200,
    win = { border = "rounded" },
    icons = { mappings = false },
  },
}
