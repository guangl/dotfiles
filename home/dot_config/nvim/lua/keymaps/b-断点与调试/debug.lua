-- 空格 b 分组。只在执行调试动作时加载插件。
local function dap(action)
  return function()
    require("dap")[action]()
  end
end

return {
  { "b", dap("toggle_breakpoint"), desc = "切换断点" },

  {
    "B",
    function()
      vim.ui.input({ prompt = "断点条件：" }, function(input)
        if input and vim.trim(input) ~= "" then
          require("dap").set_breakpoint(vim.trim(input))
        end
      end)
    end,
    desc = "设置条件断点"
  },

  {
    "r",
    function()
      if vim.bo.filetype ~= "rust" then return vim.notify("请在 Rust 源文件中选择调试目标") end
      if not vim.lsp.get_clients({ bufnr = 0, name = "rust-analyzer" })[1] then
        return vim.notify("请等待 rust-analyzer 就绪")
      end
      require("dap")
      vim.cmd("RustLsp debuggables")
    end,
    desc = "选择 Rust 调试目标"
  },

  { "c", dap("continue"), desc = "继续执行" },
  { "n", dap("step_over"), desc = "单步跳过" },
  { "i", dap("step_into"), desc = "单步进入" },
  { "o", dap("step_out"), desc = "跳出函数" },
  { "x", dap("terminate"), desc = "结束调试" },
  { "l", dap("run_last"), desc = "重新调试" },
  { "D", dap("clear_breakpoints"), desc = "清除全部断点" },

  {
    "u",
    function()
      require("dap")
      require("dapui").toggle()
    end,
    desc = "切换调试面板"
  },

  {
    "e",
    function()
      require("dap")
      require("dapui").eval()
    end,
    desc = "查看表达式的值"
  }
}
