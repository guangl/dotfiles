-- 检查导航命令、数据库文件和项目路径的打开方式，使用临时目录隔离测试文件。
local api, fn = vim.api, vim.fn
local open = require("files.open")

local function check_commands()
  local commands = api.nvim_get_commands({ builtin = false })
  local dashboard = require("ui.dashboard").preset.keys
  local expected = {
    n = "NewFile", f = "FindFiles", r = "RecentFiles",
    g = "GrepText", p = "RecentProjects", c = "FindConfig", e = "EditConfig", s = "LastSession",
  }
  for _, entry in ipairs(dashboard) do
    local name = expected[entry.key]
    assert(name and entry.action == ":" .. name and commands[name], entry.key)
    expected[entry.key] = nil
  end
  assert(not next(expected), "主页缺少命令")

  -- 截获选择器参数，不打开交互浮窗。
  local picker = require("snacks").picker
  local function capture(source, invoke)
    local original, opts = picker[source], nil
    picker[source] = function(options) opts = options end
    local ok, err = pcall(invoke)
    picker[source] = original
    assert(ok, err)
    return assert(opts, source)
  end
  local function keys(lhs) return function() api.nvim_feedkeys(lhs, "mx", false) end end
  assert(capture("recent", keys(" fr")).confirm == open.confirm)
  assert(capture("recent", function() vim.cmd("RecentFiles init.lua") end).pattern == "init.lua")
  assert(capture("files", function() vim.cmd("FindFiles init.lua") end).pattern == "init.lua")
  local config = capture("files", function() vim.cmd("FindConfig mini_p") end)
  assert(config.cwd == fn.stdpath("config") and config.pattern == "mini_p")
  assert(capture("files", keys(" hc")).cwd == config.cwd)
  assert(capture("grep", function() vim.cmd("GrepText two words") end).search == "two words")
  assert(capture("grep", keys(" sg")).search == nil)
  local projects = capture("projects", function() vim.cmd("RecentProjects demo") end)
  assert(projects.pattern == "demo" and vim.deep_equal(projects.dev, {}))
end

local function check_duckdb(dir)
  if fn.executable("duckdb") ~= 1 then return end
  local path = dir .. "/test [1].DuckDB"
  local result = vim.system({ "duckdb", path, "-c", "create table t as select 1 as x" }):wait()
  assert(result.code == 0, result.stderr)
  local tabs = #api.nvim_list_tabpages()
  local function check_workspace()
    assert(#api.nvim_list_tabpages() == tabs + 1 and vim.bo.filetype == "sql")
    assert(vim.b.db == "duckdb:" .. vim.uv.fs_realpath(path) and vim.b.sql_dialect == "duckdb")
    assert(fn.winnr("$") == 3 and vim.t.duckdb_editor == api.nvim_get_current_buf())
    local layout = fn.winlayout()[2]
    local tables = api.nvim_win_get_buf(layout[1][2])
    local results = api.nvim_win_get_buf(layout[2][2][2][2])
    assert(api.nvim_buf_get_lines(tables, 0, 1, false)[1] == "t")
    api.nvim_feedkeys(vim.keycode("<C-h><CR><C-l>"), "mx", false)
    assert(api.nvim_buf_get_lines(results, 2, 3, false)[1] == "1")
    assert(vim.bo.filetype == "sql")
    vim.cmd.quit()
    assert(#api.nvim_list_tabpages() == tabs)
  end
  vim.cmd.tabnew()
  vim.cmd.edit({ args = { path }, magic = { file = false, bar = false } })
  check_workspace()
  open.file(path)
  check_workspace()
end

local function check_open(dir)
  local tabs = #api.nvim_list_tabpages()
  local first, second = dir .. "/foo1.txt", dir .. "/foo[1].txt"
  fn.writefile({ "one", "last" }, first)
  fn.writefile({ "two" }, second)
  open.file(first)
  local win = api.nvim_get_current_win()
  local first_buf = api.nvim_get_current_buf()
  assert(api.nvim_get_current_line() == "one")
  open.file(second)
  local second_buf = api.nvim_get_current_buf()
  assert(api.nvim_get_current_line() == "two", "方括号被当作文件名模式")

  local closed = false
  local picker = {
    selected = function() return { { file = first, pos = { 99, 1 } } } end,
    norm = function(_, run) run() end,
    close = function() closed = true end,
  }
  open.confirm(picker, nil, {})
  assert(closed and vim.deep_equal(api.nvim_win_get_cursor(0), { 2, 1 }))
  assert(api.nvim_get_current_win() == win and #api.nvim_list_tabpages() == tabs + 2)
  vim.cmd("tab split")
  local same_tab = api.nvim_get_current_win()
  open.file(first)
  assert(api.nvim_get_current_win() == same_tab, "应优先复用当前标签页")
  vim.cmd.tabclose()
  vim.cmd.tabclose()
  vim.cmd.tabclose()
  api.nvim_buf_delete(first_buf, {})
  api.nvim_buf_delete(second_buf, {})
end

local function check_project(dir)
  -- 只检查选择结果，不启动项目和终端。
  local project = require("project.command")
  local root = dir .. "/example"
  local function write(file, contents)
    fn.writefile({ contents or "" }, root .. "/" .. file)
  end
  local function expect(args, ft)
    local actual = project.resolve(root, ft)
    assert(vim.deep_equal(actual, args), vim.inspect(actual))
  end
  fn.mkdir(root .. "/src", "p")
  write("Makefile")
  assert(project.root(root .. "/src") == root)
  write("main.py")
  expect(nil)
  expect({ "python3", "main.py" }, "python")
  write("pyproject.toml")
  write("__main__.py")
  expect({ "python3", "." })
  fn.mkdir(root .. "/.venv/bin", "p")
  write(".venv/bin/python")
  expect({ root .. "/.venv/bin/python", "." })
  write("go.mod")
  expect({ "go", "run", "." })
  write("package.json", "{")
  expect(nil)
  write("package.json", '{"scripts":{"start":"test"}}')
  write("pnpm-lock.yaml")
  expect({ "pnpm", "run", "start" })
  write("package.json", '{"packageManager":"yarn@4","scripts":{"start":"test","dev":"test"}}')
  expect({ "yarn", "run", "dev" })
  write("Cargo.toml")
  expect({ "cargo", "run" })
  write("src/package.json", "{}")
  assert(project.root(root .. "/src") == root .. "/src")
end

return function(dir)
  check_commands()
  check_open(dir)
  check_duckdb(dir)
  check_project(dir)
end
