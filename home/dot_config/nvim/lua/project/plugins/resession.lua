-- 启动时加载会话插件，使项目模块能及时注册保存和恢复逻辑。文件筛选由 project/session.lua 处理。
return {
  "stevearc/resession.nvim",
  lazy = false,
  config = function() require("project.session").setup() end,
}
