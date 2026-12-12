-- Quickfix 列表只用于浏览。展开时向匹配行前后各追加两行上下文，避免直接在列表中改动源文件。
return {
  "stevearc/quicker.nvim",
  ft = "qf",
  opts = {
    -- 搜索和诊断结果只用于查看，批量替换仍走 Grug Far。
    edit = { enabled = false },
    keys = {
      {
        ">",
        function() require("quicker").expand({ before = 2, after = 2, add_to_existing = true }) end,
        desc = "展开匹配行的上下文",
      },
      { "<", function() require("quicker").collapse() end, desc = "收起上下文" },
    },
  },
}
