-- 检查 SQL 编辑映射、格式化、参数绑定和连接处理。模拟驱动时检查传入的数据而非执行真实查询。
local api, fn = vim.api, vim.fn
local encoding = require("files.encoding")

-- 只触发本配置的文件类型回调，测试不启动语言服务器。
local function filetype(ft)
  vim.cmd("noautocmd setlocal filetype=" .. ft)
  api.nvim_exec_autocmds("FileType", { group = "SQLFileTabs", pattern = ft })
end

local function check_maps()
  local original, newer = function() end, function() end
  vim.keymap.set("x", "g+", original, { buffer = 0 })
  local function map(mode, lhs) return fn.maparg(lhs, mode, false, true) end
  filetype("sql")
  assert(map("x", "g+").desc == "包裹 SQL Hint")
  assert(map("x", "g/").desc == "包裹 SQL 块注释")
  for _, ft in ipairs({ "mysql", "plsql" }) do
    filetype(ft)
    assert(map("n", "<C-l>").desc == "跳到右侧窗口")
  end
  vim.keymap.set("x", "g/", newer, { buffer = 0 })
  filetype("text")
  assert(map("x", "g+").callback == original and map("x", "g/").callback == newer)
  for _, key in ipairs({ "h", "j", "k", "l" }) do
    assert(map("n", "<C-" .. key .. ">").buffer ~= 1)
  end
end

local function check_formatting(dir)
  local path = dir .. "/sql-encoding.txt"
  local raw = "select '" .. string.char(0xd6, 0xd0, 0xce, 0xc4) .. "' from dual;"
  fn.writefile({ raw }, path)
  vim.cmd.tabedit(path)
  vim.bo.undofile = false
  local buf = api.nvim_get_current_buf()
  encoding.reopen("utf-8")()
  filetype("sql")
  local notify, message = vim.notify, nil
  vim.notify = function(msg) message = msg end
  for _, keys in ipairs({ ":Format<CR>", " df", "V df", "v$ df" }) do
    message = nil
    local tick = api.nvim_buf_get_changedtick(buf)
    api.nvim_feedkeys(vim.keycode(keys), "mx", false)
    api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    assert(message and message:find("UTF-8", 1, true), keys)
    assert(api.nvim_buf_get_changedtick(buf) == tick and api.nvim_get_current_line() == raw)
  end
  vim.notify = notify
  assert(not pcall(vim.cmd.write) and fn.readfile(path)[1] == raw)
  encoding.reopen("gbk")()
  assert(api.nvim_get_current_line() == "select '中文' from dual;")
  filetype("sql")
  if fn.executable("sql-formatter") == 1 then
    -- 实际验证带中文的部分选区及 GBK 写回。
    api.nvim_win_set_cursor(0, { 1, 0 })
    api.nvim_feedkeys("v11l df", "mx", false)
    local result = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    assert(result:gsub("%s+", " ") == "select '中文' from dual;", result)
    vim.cmd("silent write")
    local saved = fn.iconv(table.concat(fn.readfile(path), "\n"), "gbk", "utf-8")
    assert(saved:gsub("%s+", " ") == "select '中文' from dual;", saved)
  end

  -- 独立模拟格式化器去掉首尾空白、改写选区内部，精确检查字节边界。
  local formatter = require("database.formatter")
  local run = formatter.run
  formatter.run = function(sql) return { vim.trim(sql):upper() } end
  local function edit(sql, keys, expected)
    api.nvim_buf_set_lines(buf, 0, -1, false, { sql })
    api.nvim_win_set_cursor(0, { 1, 0 })
    api.nvim_feedkeys(keys, "mx", false)
    local result = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    assert(result == expected, keys .. " " .. vim.inspect(result))
  end
  edit("select 1 from dual;", "v8l df", "SELECT 1 from dual;")
  edit("select a from tab;", "6lv6l df", "select A FROM tab;")
  edit("select a + b from t;", "12lv6h df", "select A + B from t;")
  edit("select\t\ta \tfrom dual;", "6lv4l df", "select\t\tA \tfrom dual;")
  formatter.run = run
  api.nvim_buf_delete(buf, { force = true })
end

local function check_retry(dir)
  local path = dir .. "/missing/retry.txt"
  vim.cmd.tabedit(path)
  vim.bo.undofile = false
  local buf = api.nvim_get_current_buf()
  check_maps()
  filetype("sql")
  api.nvim_set_current_line("select 1;")
  local db = require("database.actions")
  local format = db.format_lines
  db.format_lines = function() return nil, "上次的格式化错误" end
  local ok, err = pcall(vim.cmd.write)
  db.format_lines = format
  assert(not ok and tostring(err):find("E212") and vim.b.save_format_result)
  fn.mkdir(dir .. "/missing", "p")
  local select, notify, stale = vim.ui.select, vim.notify, false
  vim.ui.select = function(_, _, cb) cb("utf-8") end
  vim.notify = function(msg) stale = stale or msg == "上次的格式化错误" end
  encoding.convert()
  vim.cmd("silent write")
  vim.ui.select, vim.notify = select, notify
  assert(not stale and not vim.b.save_format_result and fn.readfile(path)[1] == "select 1;")
  vim.cmd.tabclose()
  api.nvim_buf_delete(buf, {})
end

local function check_mysql()
  if fn.executable("sql-formatter") == 0 then return end
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_call(buf, function()
    vim.cmd("noautocmd setlocal filetype=mysql")
    local formatted, err = require("database.actions").format_lines(buf, "select 1 # note\nfrom t;")
    assert(formatted, err)
    assert(table.concat(formatted, "\n"):find("# note", 1, true))
  end)
  api.nvim_buf_delete(buf, { force = true })
end

local function check_dm_bind()
  local bind = require("database.dm_bind")
  assert(bind.count([[select ?, '?''?', "?", /* ? */ ? -- ?
    from dual]]) == 2)
  local source = api.nvim_create_buf(true, false)
  local owner = api.nvim_get_current_buf()
  local select = vim.ui.select
  vim.ui.select = function(items, _, done)
    assert(vim.tbl_contains(items, source) and not vim.tbl_contains(items, owner))
    done(source)
  end
  bind.choose(function() assert(vim.b.dm_param_buf == source) end)
  vim.ui.select = select
  api.nvim_buf_set_lines(source, 0, -1, false, { "007", "O'Brien", "", [[\N]] })
  assert(vim.deep_equal(bind.values(4), { "007", "O'Brien", "", vim.NIL }))
  assert(not bind.values(3))
  api.nvim_buf_set_lines(source, 0, -1, false, {
    "PARAMS(SEQNO, TYPE, DATA) = {(1, VARCHAR, '甲", "乙'), (2, INT, NULL), (3, VARCHAR, 'NULL')}",
  })
  assert(vim.deep_equal(bind.values(3), { "甲\n乙", vim.NIL, "NULL" }))
  api.nvim_buf_delete(source, { force = true })
  assert(not bind.values(3))
  vim.b.dm_param_buf = nil
end

local function check_placeholders()
  local markers = require("database.placeholders")
  local function check(kind, sql, n, expected)
    local count, query = markers.scan(sql, kind)
    assert(count == n and query == expected, vim.inspect({ count, query }))
  end
  check("dameng", [[select V$SESSION, '$id', ":col", q'[it''s :x]', :name /* $2 */ from dual -- ?]],
    1, [[select V$SESSION, '$id', ":col", q'[it''s :x]', ? /* $2 */ from dual -- ?]])
  assert(not markers.scan("select $0 from dual", "dameng"))
  assert(not markers.scan("select ?, :name from dual", "dameng"))
  check("duckdb", "select $code, $code, $id", 2, "select $1, $1, $2")
  check("duckdb", "select ?, $$?$$, '?' /* ? */", 1, "select $1, $$?$$, '?' /* ? */")
  check("postgresql", "select $2, $1, $2, $tag$?$tag$", 2, "select $2, $1, $2, $tag$?$tag$")
  check("postgresql", "select data ? 'abc', ?::int, data ?| array['x']",
    1, "select data ? 'abc', $1::int, data ?| array['x']")
  check("oracle", "select :id, :ID, :code, q'[isn''t ? :x]' from dual",
    2, "select :p1, :p1, :p2, q'[isn''t ? :x]' from dual")
  check("oracle", "select :2, :1, :2 from dual", 2, "select :p2, :p1, :p2 from dual")
  assert(not markers.scan("select ?, $1", "postgresql"))
  assert(markers.kind("postgres://localhost/db") == "postgresql")
  assert(not markers.kind("mysql://localhost/db"))
end

local function check_dm_split(url, dir)
  local bind = require("database.dm_bind")
  vim.cmd.tabnew()
  local owner = api.nvim_get_current_buf()
  vim.b.db = url
  local sql = "SELECT ?, ? FROM DUAL -- " .. dir
  api.nvim_set_current_line(sql)
  local calls = 0
  local function run(query, conn)
    assert(api.nvim_get_current_buf() == owner and conn == url)
    calls = calls + 1
    if query == sql then assert(vim.deep_equal(bind.values(2), { "甲", "007" })) end
  end
  bind.open("SELECT '?' FROM DUAL -- ?", url, run)
  assert(calls == 1 and not vim.b.dm_param_buf)
  bind.open(sql, url, run)
  vim.cmd.stopinsert()
  local buf = api.nvim_get_current_buf()
  assert(buf ~= owner and vim.b[owner].dm_param_buf == buf and calls == 1)
  assert(vim.bo.buftype == "nofile" and not vim.bo.swapfile and not vim.bo.undofile)
  assert(fn.win_getid(fn.winnr("h")) == fn.bufwinid(owner))
  local path = vim.b.dm_param_path
  api.nvim_feedkeys(vim.keycode("i甲<CR>007<Esc>"), "mx", false)
  assert(vim.wait(500, function() return calls == 2 end))
  assert(fn.getfperm(path) == "rw-------")
  assert(calls == 2 and api.nvim_get_current_buf() == owner)
  bind.open(sql, url, run)
  assert(calls == 3 and vim.b.dm_param_buf == buf)
  bind.open("SELECT ? FROM DUAL", url, run)
  vim.cmd.stopinsert()
  assert(api.nvim_get_current_buf() == buf and calls == 3)
  api.nvim_feedkeys("q", "mx", false)
  assert(not api.nvim_buf_is_valid(buf))
  bind.open(sql, url, run)
  vim.cmd.stopinsert()
  assert(vim.deep_equal(api.nvim_buf_get_lines(0, 0, -1, false), { "甲", "007" }))
  api.nvim_feedkeys(vim.keycode("i<C-s>"), "mx", false)
  assert(vim.wait(500, function() return calls == 4 end))
  assert(api.nvim_get_current_buf() == owner)
  vim.cmd("tabclose!")
  fn.delete(path)
  if api.nvim_buf_is_valid(owner) then api.nvim_buf_delete(owner, { force = true }) end
end

local function check_dm_order()
  local dm = dofile(vim.fn.stdpath("config") .. "/lua/database/dameng.lua")
  local adapters = require("dadbod-grip.adapters")
  local input, run = vim.fn.inputsecret, adapters.run_cmd
  local source = api.nvim_create_buf(false, true)
  local previous = vim.b.dm_param_buf
  vim.b.dm_param_buf = source
  api.nvim_buf_set_lines(source, 0, -1, false, { "O'Brien", [[\N]] })
  vim.fn.inputsecret = function() return "dummy" end
  local payload
  adapters.run_cmd = function(cmd, _, opts)
    assert(cmd[2] == "--bind")
    payload = vim.json.decode(opts.stdin:match("^dummy\n(.*)$"))
    return '{"rows":[]}', "", 0
  end
  local ok, err = pcall(function()
    local function check(expr, expected, values)
      payload = nil
      assert(dm.query("SELECT " .. expr .. " FROM DUAL", "dameng://test@localhost:5238"))
      assert(vim.deep_equal(payload, { "SELECT " .. expected .. " FROM DUAL", values }))
    end
    check("?, ?", "?, ?", { "O'Brien", vim.NIL })
    check("$2, $1, $2", "?, ?, ?", { vim.NIL, "O'Brien", vim.NIL })
    for _, expr in ipairs({ "$name, $id, $name", ":name, :id, :NAME", "$name, :id, :name" }) do
      check(expr, "?, ?, ?", { "O'Brien", vim.NIL, "O'Brien" })
    end
  end)
  vim.fn.inputsecret, adapters.run_cmd = input, run
  vim.b.dm_param_buf = previous
  api.nvim_buf_delete(source, { force = true })
  assert(ok, err)
end

local function check_dm_password()
  local dm = dofile(vim.fn.stdpath("config") .. "/lua/database/dameng.lua")
  local adapters = require("dadbod-grip.adapters")
  local input, run = vim.fn.inputsecret, adapters.run_cmd
  local prompts, calls, fail = 0, 0, false
  local url = "dameng://test@localhost:5238"
  vim.fn.inputsecret = function()
    prompts = prompts + 1
    return prompts == 1 and "" or "test-secret"
  end
  adapters.run_cmd = function(cmd, _, opts)
    calls = calls + 1
    assert(#cmd == 1 and cmd[1]:match("/bin/nvim%-dameng$"))
    assert(opts.stdin == "test-secret\nSELECT 1 FROM DUAL")
    assert(not vim.inspect(opts.env):find("test-secret", 1, true))
    if fail then return "", "error", 1 end
    return '{"rows":[["1"]]}', "", 0
  end
  local ok, err = pcall(function()
    assert(not dm.ping(url) and calls == 0)
    assert(dm.ping(url) and dm.ping(url) and prompts == 2)
    assert(dm.ping(url .. "0") and prompts == 3)
    fail = true
    assert(not dm.ping(url))
    fail = false
    assert(dm.ping(url) and prompts == 4)
  end)
  vim.fn.inputsecret, adapters.run_cmd = input, run
  assert(ok, err)
end

return function(dir)
  check_placeholders()
  for _, url in ipairs({ "dameng://test@localhost:5238", "duckdb::memory:",
    "postgresql://localhost/test", "oracle://test@localhost:1521/demo" }) do
    check_dm_split(url, dir)
  end
  check_dm_order()
  check_dm_password()
  check_dm_bind()
  check_mysql()
  check_formatting(dir)
  check_retry(dir)
end
