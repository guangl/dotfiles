-- 通过断点快捷键或 Rust 调试目标按需加载，固定监听器名称以支持重复保存。
return {
  "mfussenegger/nvim-dap",
  lazy = true,

  dependencies = {
    "nvim-neotest/nvim-nio",
    "rcarriga/nvim-dap-ui",
    "theHamsta/nvim-dap-virtual-text",
  },

  config = function()
    local dap = require("dap")
    local dapui = require("dapui")

    -- 调试面板
    dapui.setup({
      layouts = {
        {
          elements = {
            { id = "scopes",      size = 0.45 },
            { id = "stacks",      size = 0.30 },
            { id = "breakpoints", size = 0.25 },
          },
          size = 40,
          position = "left",
        },
        {
          elements = {
            { id = "repl", size = 1 },
          },
          size = 10,
          position = "bottom",
        },
      },
    })

    -- 在源码旁显示变量值
    require("nvim-dap-virtual-text").setup({
      commented = true,
    })

    -- 调试开始时自动打开面板
    dap.listeners.after.event_initialized["dapui"] = function()
      dapui.open()
    end

    -- 调试结束时关闭面板
    dap.listeners.before.event_terminated["dapui"] = function()
      dapui.close()
    end

    dap.listeners.before.event_exited["dapui"] = function()
      dapui.close()
    end

    -- 断点图标
    vim.fn.sign_define("DapBreakpoint", {
      text = "●",
      texthl = "DiagnosticError",
    })

    vim.fn.sign_define("DapBreakpointCondition", {
      text = "◆",
      texthl = "DiagnosticWarn",
    })

    vim.fn.sign_define("DapStopped", {
      text = "▶",
      texthl = "DiagnosticWarn",
    })
  end,
}
