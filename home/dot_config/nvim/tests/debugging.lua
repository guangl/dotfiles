-- 使用真实插件和已注册的映射检查 API 名称，替换动作以免测试启动调试进程。
return function()
  local dap = require("dap")
  local function key(suffix)
    return assert(vim.fn.maparg("<leader>b" .. suffix, "n", false, true).callback)
  end
  local old = vim.ui.input
  local function check(action, plugin, method)
    local fn = plugin[method]
    assert(type(fn) == "function", method)
    local calls = {}
    plugin[method] = function(...) calls[#calls + 1] = { ... } end
    local ok, err = pcall(key(action))
    plugin[method] = fn
    assert(ok, err)
    assert(#calls == 1, action)
    return calls[1]
  end
  for action, method in pairs({
    b = "toggle_breakpoint", D = "clear_breakpoints", c = "continue", i = "step_into",
    o = "step_out", n = "step_over", x = "terminate", l = "run_last",
  }) do check(action, dap, method) end
  vim.ui.input = function(_, cb)
    cb(nil)
    cb("  ")
    cb("  value == 21  ")
  end
  local ok, args = pcall(check, "B", dap, "set_breakpoint")
  vim.ui.input = old
  assert(ok and args[1] == "value == 21", tostring(args))
  check("u", require("dapui"), "toggle")
  check("e", require("dapui"), "eval")
  assert(type(key("r")) == "function")
  local opts = require("rustaceanvim.config.internal").dap
  assert(opts.autoload_configurations == false)
  assert(opts.configuration.type == "lldb" and opts.configuration.console == "internalConsole")
  local adapter = opts.adapter()
  if adapter then assert(adapter.name == "lldb" and vim.fn.executable(adapter.command) == 1) end
  assert(vim.fn.exists(":DapVirtualTextToggle") == 2)
end
