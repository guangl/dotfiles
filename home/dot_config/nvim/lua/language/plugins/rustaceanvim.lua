-- 将 Rust 工具生成的命令和参数传给 Snacks 终端，保留运行目录及环境变量。
-- 选定的目标按命令、目录和环境复用浮窗，与整个项目的运行和测试分开。
local executor = {
  execute_command = function(cmd, args, cwd, opts)
    local terminal = require("snacks").terminal
    local argv = vim.list_extend({ cmd }, args)
    local options = {
      cwd = cwd,
      env = opts and opts.env,
      count = 3,
      auto_close = false,
      win = require("project.run").window("Rust · " .. (args[1] or cmd)),
      create = false,
    }
    local previous = terminal.get(argv, options)
    if previous then
      local job = vim.b[previous.buf].terminal_job_id
      if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
        previous:show():focus()
        return
      end
      previous:close()
    end
    options.create = nil
    terminal.get(argv, options)
  end,
}

return {
  "mrcjkb/rustaceanvim",
  lazy = false,

  init = function()
    vim.g.rustaceanvim = {
      tools = {
        executor = executor,
        test_executor = executor,
        crate_test_executor = executor,
      },

      -- 选择目标后再查找调试器，兼容 Xcode 和独立 Command Line Tools。
      dap = {
        autoload_configurations = false,
        -- 直接由 LLDB 启动进程，避开 macOS 集成终端的 runInTerminal 握手超时。
        configuration = {
          type = "lldb",
          name = "Rust LLDB",
          request = "launch",
          console = "internalConsole",
          stopOnEntry = false,
        },
        adapter = function()
          local command = vim.fn.exepath("lldb-dap")
          if command == "" and vim.fn.executable("xcrun") == 1 then
            local result = vim.system({ "xcrun", "--find", "lldb-dap" }, { text = true }):wait(3000)
            if result.code == 0 then command = vim.trim(result.stdout) end
          end
          if command == "" or vim.fn.executable(command) ~= 1 then return false end
          return { type = "executable", command = command, name = "lldb" }
        end,
      },

      server = {
        default_settings = {
          ["rust-analyzer"] = {
            cargo = {
              allFeatures = true,
              buildScripts = {
                enable = true,
              },
            },

            check = {
              command = "clippy",
            },

            procMacro = {
              enable = true,
            },
          },
        },
      },
    }
  end
}
