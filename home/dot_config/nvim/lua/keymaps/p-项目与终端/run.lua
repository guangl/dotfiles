-- 空格 p 分组。项目运行、测试和交互终端分开管理，隐藏浮窗后可再次打开原来的任务。
local project = require("project.run")
return {
  { "h", project.hide, desc = "隐藏当前浮动终端" },
  { "p", project.run, desc = "运行当前项目" },
  { "t", project.test, desc = "运行项目测试" },
  { "s", project.shell, desc = "打开项目浮动终端" },
}
