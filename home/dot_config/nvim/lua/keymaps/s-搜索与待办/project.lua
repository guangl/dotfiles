-- 空格 s 分组。项目级批量替换和待办检索使用各自面板，查看待办不会进入替换流程。
return {
  { "b", "<cmd>GrugFar<cr>", desc = "批量搜索替换" },
  {
    "t",
    function() Snacks.picker.todo_comments({ title = "项目待办" }) end,
    desc = "搜索 TODO 和 FIXME",
  },
}
