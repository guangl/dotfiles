-- 仅对 Markdown 启用渲染。限制处理的文件大小，语法结构和图标分别来自两个依赖。
return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = { "markdown" },
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "nvim-mini/mini.icons",
  },

  opts = {
    enabled = true,
    max_file_size = 1.5,
    -- 输入时保持上下文渲染，选中文本时显示原文。
    render_modes = { "n", "i", "c", "t" },
    win_options = {
      concealcursor = { rendered = "nc" },
    },

    heading = {
      enabled = true,
      sign = false,
    },

    code = {
      enabled = true,
      sign = false,
      style = "full",
      width = "block",
      left_pad = 2,
      right_pad = 2,
    },

    pipe_table = {
      enabled = true,
      style = "full",
      preset = "round",
      cell = "trimmed",
      wrap = true,
      grid = true,
    },

    checkbox = {
      enabled = true,
    },

    quote = {
      enabled = true,
    },

    anti_conceal = {
      enabled = true,
      disabled_modes = { "n", "c" },
    },
  },
}
