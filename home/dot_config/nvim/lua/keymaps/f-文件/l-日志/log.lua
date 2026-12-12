return {
  { "g", function() require("editor.log_search")() end, desc = "按编码搜索日志" },
  { "h", function() require("editor.log").highlight() end, desc = "切换日志高亮" },
  { "r", function() require("editor.log").read() end, desc = "切换日志阅读模式" },
}
