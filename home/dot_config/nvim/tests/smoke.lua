-- 汇总配置语法、命令和功能回归检查。测试会调整当前进程的事件和窗口，使用独立 Neovim 进程运行。
-- 运行方式见 README。只在单独的无界面进程中运行。
local function check()
  local root = vim.fn.stdpath("config")
  local api = vim.api
  assert(vim.v.errmsg == "", vim.v.errmsg)
  assert(vim.fn.maparg("<leader>ff", "n") ~= "", "加载 which-key 之前应可使用快捷键")
  -- 临时测试文件不应触发语言服务器或解析器的自动下载。
  for _, group in ipairs({ "InstallLspOnFileType", "TreesitterOnFileType" }) do
    api.nvim_clear_autocmds({ group = group })
  end
  for _, pattern in ipairs({ "init.lua", "lua/**/*.lua", "tests/*.lua" }) do
    for _, path in ipairs(vim.fn.globpath(root, pattern, false, true)) do
      assert(loadfile(path))
    end
  end
  -- 在其他测试触发输入和文件事件前，检查空白启动没有提前加载功能插件。
  local plugins = require("lazy.core.config").plugins
  for _, name in ipairs({ "blink.cmp", "dadbod-grip.nvim", "nvim-ufo", "quicker.nvim",
      "rainbow-delimiters.nvim", "todo-comments.nvim", "mini.align",
      "nvim-dap", "nvim-dap-ui", "nvim-dap-virtual-text", "nvim-nio" }) do
    assert(not plugins[name]._.loaded, "空白启动提前加载了 " .. name)
  end
  for _, name in ipairs({ "GripConnect", "GripQuery", "UfoInspect", "BlinkCmp", "TodoQuickFix" }) do
    assert(vim.fn.exists(":" .. name) == 2, name)
  end
  -- 在其他测试触发插入模式前，模拟先进入 Picker 搜索框。
  dofile(root .. "/tests/mini_pairs.lua")
  assert(plugins["blink.cmp"]._.loaded and plugins["nvim-ufo"]._.loaded, "首次输入未加载补全或折叠")
  assert(not plugins["dadbod-grip.nvim"]._.loaded, "普通 Lua 输入不需要 Grip")
  local sql = api.nvim_create_buf(false, true)
  api.nvim_buf_call(sql, function() vim.bo.filetype = "sql" end)
  assert(plugins["dadbod-grip.nvim"]._.loaded, "SQL 类型未加载 Grip")
  assert(require("dadbod-grip.adapters").kind("dameng://test") == "dameng")
  api.nvim_buf_delete(sql, { force = true })
  require("lazy").load({ plugins = { "which-key.nvim" } })
  for _, name in ipairs({ "NvimInstall", "Format", "FindFiles", "EditConfig", "NewFile" }) do
    assert(vim.fn.exists(":" .. name) == 2, name)
  end
  local counts = dofile(root .. "/tests/regression.lua")
  print(("通过：%d 个菜单项、命令、语言工具、导航、编码、SQL、文本编辑、写回保护和补全热加载"):format(counts.keymaps))
end

local ok, err = xpcall(check, debug.traceback)
if not ok then
  print(err)
  vim.cmd.cquit(1)
end
