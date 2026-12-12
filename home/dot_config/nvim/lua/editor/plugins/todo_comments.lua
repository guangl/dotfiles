-- 高亮待办注释但不占用标记列。排除日志、大文件及批量替换界面，避免在结果中重复标记。
return {
  "folke/todo-comments.nvim",
  event = { "BufReadPost", "BufNewFile", "InsertEnter" },
  cmd = { "TodoTrouble", "TodoFzfLua", "TodoTelescope", "TodoLocList", "TodoQuickFix" },
  dependencies = { "nvim-lua/plenary.nvim" },
  opts = {
    signs = false,
    highlight = { exclude = { "bigfile", "log", "grug-far" } },
  },
}
