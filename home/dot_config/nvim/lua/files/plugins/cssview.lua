-- CsvView 按命令加载。边框只改变表格的显示方式，原文件仍使用 CSV 分隔符。
return {
  "hat0uma/csvview.nvim",
  cmd = {
    "CsvViewEnable",
    "CsvViewDisable",
    "CsvViewToggle",
  },
  opts = {
    view = {
      display_mode = "border",
    },
  },
}
