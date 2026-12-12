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
