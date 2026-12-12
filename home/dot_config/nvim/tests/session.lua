-- 在临时项目中保存和恢复布局，验证无效文件过滤和未保存内容保护。
local api, fn = vim.api, vim.fn
local session = require("project.session")
local util = require("resession.util")

local function check(dir)
  local root = dir .. "/中文 项目"
  fn.mkdir(root .. "/src", "p")
  local a, b, c = root .. "/one.sql", root .. "/src/two.lua", root .. "/src/three.lua"
  for _, file in ipairs({ root .. "/Makefile", a, b, c }) do
    fn.writefile({ "first line", "second line", "third line" }, file)
  end
  fn.writefile({ "unrelated" }, dir .. "/other.txt")
  vim.cmd.tabedit(fn.fnameescape(dir .. "/other.txt"))
  local original = api.nvim_get_current_tabpage()
  local count, cwd = #api.nvim_list_tabpages(), fn.getcwd()
  vim.cmd.tabedit(fn.fnameescape(a))
  api.nvim_win_set_cursor(0, { 3, 2 })
  vim.cmd.vsplit(fn.fnameescape(b))
  api.nvim_win_set_cursor(0, { 2, 3 })
  local first = api.nvim_get_current_tabpage()
  vim.cmd.tabedit(fn.fnameescape(c))
  api.nvim_win_set_cursor(0, { 3, 4 })
  local second = api.nvim_get_current_tabpage()
  local big = root .. "/giant.log"
  fn.writefile({ string.rep("X", 1600000) }, big)
  local large = fn.bufadd(big)
  vim.bo[large].buflisted = true
  local grip = api.nvim_create_buf(true, false)
  vim.bo[grip].buftype = "acwrite"
  api.nvim_buf_set_name(grip, "grip://session-test")
  require("database.actions").new()
  local draft = api.nvim_get_current_buf()
  api.nvim_set_current_line("SELECT 'unsaved'")
  fn.setqflist({ { filename = b, lnum = 1, text = "private result" } })
  api.nvim_set_current_tabpage(second)
  assert(session.save(true))
  local select = vim.ui.select
  local list
  vim.ui.select = function(items, _, callback) list = items; callback(nil) end
  local ok, err = pcall(session.pick)
  vim.ui.select = select
  assert(ok, err)
  assert(#list >= 2 and list[1].root == root)
  local path = util.get_session_file(fn.sha256(root))
  local raw = table.concat(fn.readfile(path))
  assert(not raw:find("private result", 1, true) and not raw:find("unsaved", 1, true))
  local data = vim.json.decode(raw)
  assert(#data.tabs == 2 and #data.buffers == 3)
  assert(not raw:find("grip://", 1, true) and not raw:find("giant.log", 1, true))
  api.nvim_buf_delete(large, { force = true })
  api.nvim_buf_delete(grip, { force = true })
  assert(not session.restore() and api.nvim_buf_get_lines(draft, 0, 1, false)[1] == "SELECT 'unsaved'")
  fn.setqflist({}, "f")
  api.nvim_buf_delete(draft, { force = true })
  for _, tab in ipairs({ first, second }) do
    api.nvim_set_current_tabpage(tab)
    vim.cmd.tabclose()
  end
  for _, file in ipairs({ a, b, c }) do api.nvim_buf_delete(fn.bufnr(file), {}) end
  api.nvim_set_current_tabpage(original)
  assert(session.last())
  assert(#api.nvim_list_tabpages() == count + 2)
  assert(fn.getcwd() == root and api.nvim_buf_get_name(0) == c)
  assert(session.restore())
  assert(#api.nvim_list_tabpages() == count + 2, "重复恢复不应复制项目标签")
  local function check_cursor(pos)
    local actual = api.nvim_win_get_cursor(0)
    assert(vim.deep_equal(actual, pos), vim.inspect(actual))
  end
  check_cursor({ 3, 4 })
  vim.cmd.tabprevious()
  assert(fn.winnr("$") == 2 and fn.winlayout()[1] == "row")
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    api.nvim_set_current_win(win)
    check_cursor(api.nvim_buf_get_name(0) == a and { 3, 2 } or { 2, 3 })
  end
  for _, file in ipairs({ a, b, c }) do api.nvim_buf_delete(fn.bufnr(file), {}) end
  api.nvim_set_current_tabpage(original)
  assert(fn.getcwd() == cwd and api.nvim_get_current_line() == "unrelated")
  vim.cmd.bwipeout()
end

return function(dir)
  -- 会话的所有读取、临时写入和恢复都限定在本轮测试目录。
  local old_dir = util.get_session_dir
  util.get_session_dir = function() return dir .. "/sessions" end
  local ok, err = xpcall(function() check(dir) end, debug.traceback)
  util.get_session_dir = old_dir
  assert(ok, err)
end
