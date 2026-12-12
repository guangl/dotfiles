-- 在 Neovim 内启动 Yazi 浏览目录。初始化时关闭内置目录浏览入口，文件打开策略与其他选择器共用。
local open = require("files.open")

return {
  "mikavilpas/yazi.nvim",
  version = "*",
  cmd = "Yazi",
  dependencies = { "nvim-lua/plenary.nvim" },

  init = function()
    vim.g.loaded_netrwPlugin = 1
    vim.g.loaded_nvim_dir_plugin = true
  end,

  opts = {
    open_for_directories = true,
    open_file_function = function(path) open.file(path) end,
    hooks = {
      yazi_opened_multiple_files = function(paths)
        for _, path in ipairs(paths) do open.file(path) end
      end,
    },

    integrations = {
      -- 在 Yazi 当前目录中搜索正文。
      grep_in_directory = "snacks.picker",

      -- 只在 Yazi 选中的文件中搜索正文。
      grep_in_selected_files = function(paths)
        local files = {}
        for _, path in ipairs(paths) do
          files[#files + 1] = path:absolute()
        end

        -- 等 Yazi 浮窗关闭后，再打开搜索窗口。
        vim.defer_fn(function()
          require("snacks").picker.grep({
            title = "搜索选中的文件",
            dirs = files
          })
        end, 50)
      end,
    },
  },
}
