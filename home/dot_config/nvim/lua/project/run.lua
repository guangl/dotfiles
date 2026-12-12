-- 按项目和任务类型管理浮动终端。运行与测试分开复用，隐藏终端时保留进程和输出。
local M = {}
local command = require("project.command")
local labels = { run = "运行", test = "测试", flamegraph = "火焰图" }

local function current_project()
  if vim.b.run_project_root then return vim.b.run_project_root, "" end
  local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  local dir = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  return command.root(dir), file
end

function M.window(title)
  return {
    position = "float",
    border = "rounded",
    width = 0.85,
    height = 0.8,
    title = " " .. title .. " ",
  }
end

function M.shell()
  local root = current_project()
  require("snacks").terminal.toggle(nil, { cwd = root, win = M.window("终端 · " .. vim.fs.basename(root)) })
end

function M.hide()
  local buf = vim.api.nvim_get_current_buf()
  for _, terminal in ipairs(require("snacks").terminal.list()) do
    if terminal.buf == buf then
      terminal:hide()
      return
    end
  end
  vim.notify("请在浮动终端的普通模式下使用此按键")
end

-- 终端是否可复用取决于项目、任务和命令信息，不能只看窗口是否存在。
local function reuse(root, task, signature)
  for _, terminal in ipairs(require("snacks").terminal.list()) do
    local buffer = vim.b[terminal.buf]
    if buffer.run_project_root == root and buffer.run_project_task == task then
      local job = vim.b[terminal.buf].terminal_job_id
      if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
        if buffer.run_project_args == signature then
          terminal:show():focus()
          return true
        end
      else
        terminal:close()
      end
    end
  end
  return false
end

local function start(root, task, args, signature, profile)
  if type(args) == "table" and vim.fn.executable(args[1]) == 0 then
    vim.notify("找不到项目" .. labels[task] .. "命令：" .. args[1], vim.log.levels.ERROR)
    return
  end
  local terminal = require("snacks").terminal.open(args, {
    cwd = root,
    -- Snacks 按命令、目录和 count 区分终端。手动输入相同命令时也要保留两个窗口。
    count = ({ run = 1, test = 2, flamegraph = 4 })[task],
    auto_close = false,
    win = M.window(labels[task] .. " · " .. vim.fs.basename(root) .. (profile and " · " .. profile or "")),
  })
  vim.b[terminal.buf].run_project_root = root
  vim.b[terminal.buf].run_project_task = task
  vim.b[terminal.buf].run_project_args = signature
end

local function launch(task)
  local root, file = current_project()
  local args, profile, signature
  local cargo = vim.fn.filereadable(root .. "/Cargo.toml") == 1
  if task == "flamegraph" and not cargo then return vim.notify("未找到 Cargo.toml") end
  if (task == "run" or task == "flamegraph") and cargo then
    args, profile = require("project.rust_args").command(root)
    if not args then return end
    if task == "flamegraph" then
      -- 复用 cargo run -- 后的参数，采样实际二进制，避免把编译时间算在内。
      args = vim.list_extend({ vim.fn.expand("~/.local/bin/dev-env"), "rust-flamegraph", "--" },
        vim.list_slice(args, 4))
    end
    signature = vim.json.encode(args)
  end
  if reuse(root, task, signature) then return end
  if file ~= "" and vim.bo.modified then vim.cmd.update() end

  args = args or command.resolve(root, vim.bo.filetype, task)
  if args then return start(root, task, args, signature, profile) end
  vim.ui.input({ prompt = "在 " .. root .. " " .. labels[task] .. "：" }, function(input)
    if input and vim.trim(input) ~= "" then start(root, task, input) end
  end)
end

function M.run() launch("run") end
function M.test() launch("test") end
function M.flamegraph() launch("flamegraph") end

return M
