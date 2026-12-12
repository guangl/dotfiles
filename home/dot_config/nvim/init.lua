vim.g.mapleader = " "

-- 先应用基础选项，再加载插件。重复执行入口不会重复初始化 lazy.nvim。
require("config.options").setup()
require("config.lazy").setup()

-- 显式注册命令、界面和缓冲区事件，单独加载功能模块不会安装这些钩子。
require("config.commands").setup()
require("config.keymap_menu").setup()
require("ui.tabline").setup()
require("ui.statusline").setup()
require("database.editor").setup()
require("editor.log").setup()
require("files.open").setup()
require("files.save").setup()
require("config.reload").setup()

vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<cr>", {
  desc = "取消搜索高亮",
})
