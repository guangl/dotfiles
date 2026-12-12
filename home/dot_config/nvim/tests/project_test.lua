-- 检查项目命令解析和终端复用。运行与测试即使使用相同命令，也应保留各自的终端。
local api, fn = vim.api, vim.fn
local command = require("project.command")
local project = require("project.run")

local function check_commands(root)
  local function write(file, contents)
    assert(fn.writefile({ contents or "" }, root .. "/" .. file) == 0)
  end
  local function expect(args, ft)
    local actual = command.resolve(root, ft, "test")
    assert(vim.deep_equal(actual, args), vim.inspect(actual))
  end
  fn.mkdir(root .. "/src", "p")
  expect(nil)
  write("pytest.ini")
  assert(command.root(root .. "/src") == root)
  expect({ "python3", "-m", "pytest" })
  fn.mkdir(root .. "/.venv/bin", "p")
  write(".venv/bin/pytest")
  expect({ root .. "/.venv/bin/pytest" })
  write(".venv/bin/python")
  expect({ root .. "/.venv/bin/python", "-m", "pytest" })
  write("go.mod")
  expect({ "go", "test", "./..." })
  write("package.json", "{")
  expect(nil)
  write("package.json", '{"scripts":{"dev":"vite","test":"  "}}')
  expect(nil)
  write("package.json", '{"scripts":{"dev":"vite","test":"vitest"}}')
  write("pnpm-lock.yaml")
  expect({ "pnpm", "run", "test" })
  assert(vim.deep_equal(command.resolve(root), { "pnpm", "run", "dev" }))
  write("package.json", '{"packageManager":"yarn@4","scripts":{"test":"vitest"}}')
  expect({ "yarn", "run", "test" })
  write("Cargo.toml")
  expect({ "cargo", "test" })
  assert(vim.deep_equal(command.resolve(root), { "cargo", "run" }))
end

-- 拦截终端和输入框。手动输入相同命令也不能让项目运行和测试互相覆盖。
local function check_terminals(root)
  fn.mkdir(root, "p")
  fn.writefile({}, root .. "/Makefile")
  local buffers, opened = {}, {}
  local function buffer()
    local buf = api.nvim_create_buf(false, false)
    table.insert(buffers, buf)
    vim.bo[buf].undofile = false
    return buf
  end
  local function open(args, opts)
    assert(opts.cwd == root and opts.auto_close == false)
    local terminal = { buf = buffer(), args = args, opts = opts }
    function terminal:show() return self end
    function terminal:focus() self.focused = true end
    function terminal:close() self.closed = true end
    vim.b[terminal.buf].terminal_job_id = 123
    table.insert(opened, terminal)
    return terminal
  end
  local snacks, input, jobwait = package.loaded.snacks, vim.ui.input, fn.jobwait
  package.loaded.snacks = { terminal = { open = open, list = function() return opened end } }
  fn.jobwait = function() return { -1 } end
  local function check()
    local other = buffer()
    api.nvim_buf_set_name(other, root .. "/other.txt")
    api.nvim_buf_set_lines(other, 0, -1, true, { "unsaved" })
    api.nvim_buf_set_name(0, root .. "/current.txt")
    vim.ui.input = function(opts, cb)
      assert(opts.prompt:find("测试"))
      cb(nil)
    end
    project.test()
    assert(#opened == 0)
    vim.ui.input = function(_, cb) cb("make check") end
    project.run()
    api.nvim_set_current_line("current")
    project.test()
    assert(fn.readfile(root .. "/current.txt")[1] == "current")
    assert(vim.bo[other].modified and fn.filereadable(root .. "/other.txt") == 0)
    assert(#opened == 2 and opened[1].args == "make check" and opened[2].args == "make check")
    assert(opened[1].opts.count ~= opened[2].opts.count)
    project.test()
    assert(#opened == 2 and opened[2].focused and not opened[1].focused)
    fn.jobwait = function() return { 0 } end
    project.test()
    assert(#opened == 3 and opened[2].closed and not opened[1].closed)
    fn.writefile({}, root .. "/Cargo.toml")
    local rust = require("project.rust_args")
    local original = rust.command
    rust.command = function() return { "cargo", "run", "--", "--input", "日志 01", "", "$HOME" } end
    local ok, err = pcall(project.flamegraph)
    rust.command = original
    assert(ok, err)
    assert(vim.deep_equal(opened[4].args, {
      fn.expand("~/.local/bin/dev-env"), "rust-flamegraph", "--", "--input", "日志 01", "", "$HOME",
    }))
    assert(opened[4].opts.count ~= opened[1].opts.count and opened[4].opts.count ~= opened[2].opts.count)
    assert(type(fn.maparg("<leader>rF", "n", false, true).callback) == "function")
  end
  local ok, err = pcall(api.nvim_buf_call, buffer(), check)
  package.loaded.snacks, vim.ui.input, fn.jobwait = snacks, input, jobwait
  for _, buf in ipairs(buffers) do api.nvim_buf_delete(buf, { force = true }) end
  assert(ok, err)
end

return function(dir)
  local split = require("project.rust_args").split
  assert(vim.deep_equal(split([[--input "日志 01.txt" '' '$(echo test)' a\ b]]),
    { "--input", "日志 01.txt", "", "$(echo test)", "a b" }))
  assert(not split([["未闭合]]))
  assert(vim.deep_equal(split(""), {}))
  check_commands(dir .. "/project test")
  check_terminals(dir .. "/project manual")
end
