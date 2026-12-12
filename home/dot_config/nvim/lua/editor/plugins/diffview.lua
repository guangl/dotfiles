-- 通过 Diffview 命令按需加载差异视图和文件历史，依赖的 plenary 由插件管理器一起加载。
return {
  "sindrets/diffview.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  cmd = {
    "DiffviewOpen",
    "DiffviewClose",
    "DiffviewFileHistory",
    "DiffviewToggleFiles",
    "DiffviewRefresh",
  },
  opts = {
    use_icons = false,
    enhanced_diff_hl = true,
    view = {
      default = {
        layout = "diff2_horizontal",
      },
      merge_tool = {
        layout = "diff3_horizontal",
      },
    },
    file_panel = {
      win_config = {
        position = "left",
        width = 35,
      },
    },
  },
}
