return {
  { "b", "<cmd>GrugFar<cr>", desc = "批量搜索替换" },
  {
    "t",
    function() Snacks.picker.todo_comments({ title = "项目待办" }) end,
    desc = "搜索 TODO 和 FIXME",
  },
}
