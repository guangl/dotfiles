-- 空格 h 分组。集中放置配置入口及插件、语言工具的管理命令，安装工具与打开配置文件是独立操作。
return {
  { "i", "<cmd>NvimInstall<cr>", desc = "安装配置所需工具" },
  { "e", "<cmd>EditConfig<cr>", desc = "打开配置入口" },
  { "q", "<cmd>qa<cr>", desc = "退出 Neovim" },
  { "c", "<cmd>FindConfig<cr>", desc = "查找配置文件" },
  { "m", "<cmd>Mason<cr>", desc = "安装或更新语言工具" },
  { "p", "<cmd>Lazy<cr>", desc = "管理 Neovim 插件" },
}
