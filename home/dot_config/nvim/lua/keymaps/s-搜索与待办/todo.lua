-- 空格 s 分组。在当前文件匹配到的待办注释之间前后跳转，项目待办列表在同组 project.lua 中。
return {
  { "n", function() require("todo-comments").jump_next() end, desc = "下一处待办" },
  { "p", function() require("todo-comments").jump_prev() end, desc = "上一处待办" },
}
