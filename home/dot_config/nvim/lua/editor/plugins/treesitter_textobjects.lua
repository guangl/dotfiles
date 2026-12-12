-- 启用向前查找语法对象。先初始化插件，再交给 editor/textobjects.lua 安装选择和移动按键。
return {
  "nvim-treesitter/nvim-treesitter-textobjects",
  branch = "main",
  lazy = false,
  opts = { select = { lookahead = true } },
  config = function(_, opts)
    require("nvim-treesitter-textobjects").setup(opts)
    require("editor.textobjects").setup()
  end,
}
