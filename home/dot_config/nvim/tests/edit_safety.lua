-- 模拟格式化和选区操作期间的缓冲区变化，确认过期结果不会覆盖用户的新编辑。
local api = vim.api
local database = require("database.actions")
local format = require("editor.format")

local function filetype(ft) vim.cmd("noautocmd setlocal filetype=" .. ft) end

local function check_sql(buf)
  filetype("sql")
  api.nvim_set_current_line("select 1")
  local original = database.format_lines
  database.format_lines = function() return { "select 1" } end
  local tick = api.nvim_buf_get_changedtick(buf)
  database.format(false)
  assert(api.nvim_buf_get_changedtick(buf) == tick, "无变化的 SQL 不应产生撤销记录")

  database.format_lines = function()
    api.nvim_set_current_line("select 2")
    return { "SELECT 1" }
  end
  database.format(false)
  assert(api.nvim_get_current_line() == "select 2", "格式化覆盖了较新的编辑")
  api.nvim_feedkeys("V df", "mx", false)
  api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  assert(api.nvim_get_current_line() == "select 2", "选区被过期结果替换")

  database.format_lines = function()
    vim.cmd.tabnew()
    api.nvim_set_current_line("other")
    return { "SELECT 2" }
  end
  database.format(false)
  database.format_lines = original
  assert(api.nvim_get_current_line() == "other", "格式化写入了其他标签")
  vim.cmd("bwipeout!")
  assert(api.nvim_get_current_buf() == buf and api.nvim_get_current_line() == "SELECT 2")
end

local function check_lsp(buf)
  filetype("lua")
  local clients, count = vim.lsp.get_clients, 0
  local server = { name = "lua_ls", id = 2, offset_encoding = "utf-8" }
  function server:request_sync(method, _, _, target)
    assert(method == "textDocument/formatting" and target == buf)
    count = count + 1
    api.nvim_set_current_line("newer")
    local range = { start = { line = 0, character = 0 }, ["end"] = { line = 0, character = 5 } }
    return { result = { { range = range, newText = "stale" } } }
  end
  vim.lsp.get_clients = function()
    return { { name = "another", id = 1, request_sync = function() error("选错格式化服务") end }, server }
  end
  local result = format.run(buf, true)
  vim.lsp.get_clients = clients
  assert(count == 1 and result.level == vim.log.levels.WARN, vim.inspect(result))
  assert(api.nvim_get_current_line() == "newer")
end

local function check_lines(buf)
  api.nvim_buf_set_lines(buf, 0, -1, true, { "b", "a" })
  api.nvim_win_set_cursor(0, { 1, 0 })
  local selection = vim.o.selection
  vim.o.selection = "exclusive"
  api.nvim_feedkeys("vj es", "mx", false)
  vim.o.selection = selection
  assert(vim.deep_equal(api.nvim_buf_get_lines(buf, 0, -1, true), { "b", "a" }))
  local tick = api.nvim_buf_get_changedtick(buf)
  api.nvim_feedkeys(" ed", "mx", false)
  assert(api.nvim_buf_get_changedtick(buf) == tick)
end

local function check_encoding()
  local encoding = require("files.encoding")
  local buf = api.nvim_get_current_buf()
  api.nvim_set_current_line("中\0文")
  assert(not encoding.prepare(buf, "gbk"))
  assert(vim.b.encoding_save == vim.bo.fileencoding)
  api.nvim_set_current_line("中\0文😀")
  local ok, err = pcall(encoding.before_write, buf)
  assert(not ok and tostring(err):find("无法无损转换"), tostring(err))
end

local function check_query()
  filetype("json")
  api.nvim_buf_set_lines(0, 0, -1, true, { '{"id": 7}' })
  local query = require("files.query")
  local input, system, executable = vim.ui.input, vim.system, vim.fn.executable
  local callback
  vim.ui.input = function(_, cb) cb(".id") end
  vim.fn.executable = function(name) return name == "jq" and 1 or executable(name) end
  vim.system = function(args, opts, cb)
    -- vim.wait 期间其他插件也会启动进程，只拦截本测试的 jq 查询。
    if args[1] ~= "jq" then return system(args, opts, cb) end
    assert(args[#args] == ".id" and opts.stdin == '{"id": 7}\n')
    callback = cb
  end
  local win = api.nvim_get_current_win()
  query()
  api.nvim_set_current_line("{}")
  callback({ code = 0, stdout = "7\n" })
  local finished = false
  vim.schedule(function() finished = true end)
  assert(vim.wait(1000, function() return finished end) and api.nvim_get_current_win() == win)
  api.nvim_set_current_line('{"id": 7}')
  query()
  vim.ui.input, vim.system, vim.fn.executable = input, system, executable
  callback({ code = 0, stdout = "7\n" })
  assert(vim.wait(1000, function() return api.nvim_get_current_win() ~= win end))
  local output = api.nvim_get_current_buf()
  assert(not vim.bo.modifiable and vim.bo.buftype == "nofile" and api.nvim_get_current_line() == "7")
  vim.cmd.close()
  assert(not api.nvim_buf_is_valid(output) and api.nvim_get_current_win() == win)
end

return function()
  local notify = vim.notify
  vim.notify = function() end
  vim.cmd.tabnew()
  local buf = api.nvim_get_current_buf()
  vim.bo.undofile = false
  check_sql(buf)
  check_lsp(buf)
  check_lines(buf)
  check_encoding()
  check_query()
  vim.cmd("bwipeout!")
  vim.notify = notify
end
