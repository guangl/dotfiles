return {
  { "n", function() require("todo-comments").jump_next() end, desc = "下一处待办" },
  { "p", function() require("todo-comments").jump_prev() end, desc = "上一处待办" },
}
