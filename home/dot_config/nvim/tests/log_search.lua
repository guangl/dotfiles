-- 捕获日志选择器的回调，检查查询和结果导出，不要求手工打开选择器。
local api, fn = vim.api, vim.fn

local function capture(index)
  local picker = require("snacks").picker
  local select, grep, opts = vim.ui.select, picker.grep, nil
  vim.ui.select = function(items, _, callback) callback(items[index]) end
  picker.grep = function(options) opts = options end
  local ok, err = pcall(require("editor.log_search"))
  vim.ui.select, picker.grep = select, grep
  assert(ok, err)
  return opts
end

local function query(opts, text)
  local filter = { search = text or "" }
  opts.filter.transform(nil, filter)
  return filter.search
end

local function check_export(export)
  local actions = require("snacks.picker.actions")
  local original, count = actions.qflist, 0
  local busy = true
  local picker = { input = { filter = { search = "error" } }, is_active = function() return busy end }
  actions.qflist = function() count = count + 1 end
  local ok, err = pcall(function()
    export(picker)
    assert(count == 0)
    picker.input.filter.search = "warn"
    export(picker)
    busy = false
    assert(vim.wait(1000, function() return count == 1 end))
    picker.closed = true
    export(picker)
    assert(count == 1)
  end)
  picker.closed = true
  actions.qflist = original
  assert(ok, err)
end

return function(dir)
  assert(not capture(0), "取消选择不应启动搜索")
  local keyword = capture(1)
  check_export(keyword.actions.qflist)
  assert(keyword.cwd == fn.getcwd() and keyword.args[2] == "utf-8")
  assert(not query(keyword, "a.* -- --pre"):find(" -- ", 1, true))
  local buf = api.nvim_create_buf(false, false)
  local root = dir .. "/log search"
  fn.mkdir(root)
  api.nvim_buf_set_name(buf, root .. "/server.log.12")
  vim.bo[buf].fileencoding = "gbk"
  local errors = api.nvim_buf_call(buf, function() return capture(2) end)
  api.nvim_buf_delete(buf, { force = true })
  assert(errors.cwd == root and errors.args[2] == "gb18030" and errors.ignored)
  assert(query(capture(4), "12.*") == "")
  if fn.executable("rg") ~= 1 then return end

  local function search(opts, text)
    local args = { "rg", "--no-ignore", "--no-filename" }
    vim.list_extend(args, opts.args)
    for _, glob in ipairs(opts.glob) do vim.list_extend(args, { "-g", glob }) end
    vim.list_extend(args, { "--", query(opts, text), "." })
    local result = vim.system(args, { cwd = root, text = true }):wait()
    assert(result.code == 0, result.stderr)
    return vim.trim(result.stdout)
  end
  fn.writefile({ string.char(0xb4, 0xed, 0xce, 0xf3) }, root .. "/server.log.12")
  fn.writefile({ "ERROR" }, root .. "/server.log.1.bak")
  fn.writefile({ "ERROR" }, root .. "/other.txt")
  fn.writefile({ "WARN tid=123", "thread_id=12" }, root .. "/trace.trc")
  fn.writefile({ "a.* -- --pre" }, root .. "/app.LOG")
  assert(search(errors) == "错误")
  assert(search(capture(3)) == "WARN tid=123")
  assert(search(capture(4), "12") == "thread_id=12")
  assert(search(keyword, "a.* -- --pre") == "a.* -- --pre")
end
