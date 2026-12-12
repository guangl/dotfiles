-- 空格 f l 分组。日志搜索、高亮和只读阅读可以分别启用，退出阅读模式时恢复进入前的编辑选项。
return {
  { "g", function() require("editor.log_search")() end, desc = "按编码搜索日志" },
  { "h", function() require("editor.log").highlight() end, desc = "切换日志高亮" },
  { "r", function() require("editor.log").read() end, desc = "切换日志阅读模式" },
}
