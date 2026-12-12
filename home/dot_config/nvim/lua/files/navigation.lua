-- 文件查找、最近文件等选择器共用导航命令定义。确认后的打开策略交给 files/open.lua。
-- 主页和用户命令共用同一组入口。加载插件声明时不打开选择器。
local open = require("files.open")

local function picker(source, field, defaults)
  return function(opts)
    local args = vim.deepcopy(defaults or {})

    if source == "grep" then
      local root = require("project.session").current_root()

      if root == vim.env.HOME or root == "/" then
        vim.notify("请先打开项目文件", vim.log.levels.WARN)
        return
      end

      args.cwd = root
      args.title = "搜索正文 · " .. vim.fn.fnamemodify(root, ":~")
    end

    if opts.args ~= "" then
      args[field] = opts.args
    end

    require("snacks").picker[source](args)
  end
end

return {
  {
    name = "NewFile",
    key = "n",
    icon = "",
    desc = "新建文件",
    run = function()
      vim.cmd.enew()
      vim.cmd.startinsert()
    end,
  },
  {
    name = "FindFiles",
    key = "f",
    icon = "",
    desc = "查找文件",
    nargs = "*",
    run = picker("files", "pattern"),
  },
  {
    name = "RecentFiles",
    key = "r",
    icon = "",
    desc = "最近文件",
    nargs = "*",
    run = picker("recent", "pattern", { title = "最近文件", confirm = open.confirm }),
  },
  {
    name = "GrepText",
    key = "g",
    icon = "",
    desc = "搜索正文",
    nargs = "*",
    run = picker("grep", "search"),
  },
  {
    name = "RecentProjects",
    key = "p",
    icon = "",
    desc = "最近项目",
    nargs = "*",
    run = picker("projects", "pattern", { title = "最近项目", dev = {} }),
  },
  {
    name = "LastSession",
    key = "s",
    icon = "",
    desc = "恢复上次会话",
    run = function() require("project.session").last() end,
  },
  {
    name = "FindConfig",
    key = "c",
    icon = "",
    desc = "查找配置文件",
    nargs = "*",
    run = picker("files", "pattern", { cwd = vim.fn.stdpath("config"), title = "查找 Neovim 配置文件" }),
  },
  {
    name = "EditConfig",
    key = "e",
    icon = "",
    desc = "编辑 init.lua",
    run = function() open.file(vim.fs.joinpath(vim.fn.stdpath("config"), "init.lua")) end,
  },
}
