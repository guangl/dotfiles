-- 空格 p 分组。当前项目、上次使用和手动指定的会话分别对应不同恢复目标。
return {
  { "w", function() require("project.session").save() end, desc = "保存当前项目会话" },
  { "r", function() require("project.session").restore() end, desc = "恢复当前项目会话" },
  { "l", "<cmd>LastSession<cr>", desc = "恢复上次会话" },
  { "f", function() require("project.session").pick() end, desc = "选择项目会话" },
}
