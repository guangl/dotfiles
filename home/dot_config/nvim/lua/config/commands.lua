-- 集中注册冒号命令。文件导航的参数和帮助文字取自同一份定义，新增导航命令时到 files/navigation.lua 修改。
local M = {}
local command = vim.api.nvim_create_user_command

function M.setup()
  command("NvimInstall", function() require("language.tools.install").run() end,
    { desc = "安装当前配置需要的插件和工具" })
  command("Format", require("editor.format").command, { desc = "格式化当前文件并显示结果" })

  for _, entry in ipairs(require("files.navigation")) do
    command(entry.name, entry.run, { nargs = entry.nargs, desc = entry.desc })
  end
end

return M
