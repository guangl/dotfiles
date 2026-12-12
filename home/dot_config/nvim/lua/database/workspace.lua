-- 每个 DuckDB 查询标签维护自己的编辑区、对象列表和结果窗口。查询走只读连接，草稿按数据库和标签区分。
local M = {}
local api, fn = vim.api, vim.fn
local bind = require("database.dm_bind")
local grip = require("dadbod-grip.adapters.duckdb")

local function query(sql, url, catalog)
  return grip.query(sql, url, { workspace = true, catalog = catalog })
end

-- 按词法标记定位光标所在的语句，避免在字符串内部的分号处分割。
local function statement()
  local pos = api.nvim_win_get_cursor(0)
  local offset = api.nvim_buf_get_offset(0, pos[1] - 1) + pos[2] + 1
  local sql = table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  local tokens = require("dadbod-grip.sql_tokens").tokenize(sql, "duckdb", true)
  if not tokens then return sql end
  local start, last = 1, ""
  for _, token in ipairs(tokens) do
    if token.kind == ";" then
      last = sql:sub(start, token.start - 1)
      if offset <= token.finish then return last end
      start = token.finish + 1
    end
  end
  local rest = sql:sub(start)
  return rest:find("%S") and rest or last
end

local function fill(buf, lines)
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

local function render(data)
  local rows, widths = { data.columns }, {}
  vim.list_extend(rows, data.rows)
  for _, row in ipairs(rows) do
    for i, v in ipairs(row) do
      row[i] = v == vim.NIL and "NULL" or fn.strtrans(v)
      widths[i] = math.max(widths[i] or 0, fn.strdisplaywidth(row[i]))
    end
  end
  local lines = {}
  for j, row in ipairs(rows) do
    for i, v in ipairs(row) do
      row[i] = v .. string.rep(" ", widths[i] - fn.strdisplaywidth(v))
    end
    lines[#lines + 1] = table.concat(row, " │ ")
    if j == 1 then
      lines[2] = table.concat(vim.tbl_map(function(n) return string.rep("─", n) end, widths), "─┼─")
    end
  end
  return lines
end

local function navigation(buf)
  for _, key in ipairs({ "h", "j", "k", "l" }) do
    vim.keymap.set("n", "<C-" .. key .. ">", "<cmd>wincmd " .. key .. "<cr>", { buffer = buf })
  end
end

local function panel(title, command)
  vim.cmd(command)
  local buf = api.nvim_get_current_buf()
  vim.bo.buftype, vim.bo.bufhidden, vim.bo.buflisted = "nofile", "wipe", false
  vim.bo.swapfile, vim.bo.undofile = false, false
  vim.wo.number, vim.wo.relativenumber, vim.wo.wrap = false, false, false
  vim.wo.signcolumn, vim.wo.winbar = "no", " " .. title
  vim.b.duckdb_title = title
  navigation(buf)
  return buf
end

-- 临时查询没有普通文件路径，单独保存草稿以便重开数据库时恢复。
local function draft(buf, url)
  local dir = fn.stdpath("state") .. "/sql-drafts"
  local path = dir .. "/" .. fn.sha256(url) .. ".sql"
  if fn.filereadable(path) == 1 then api.nvim_buf_set_lines(buf, 0, -1, false, fn.readfile(path)) end
  local saved = api.nvim_buf_get_lines(buf, 0, -1, false)
  local function save()
    local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    if vim.deep_equal(lines, saved) then return end
    fn.mkdir(dir, "p", 448)
    local tmp = path .. "." .. fn.getpid()
    assert(fn.writefile(lines, tmp) == 0)
    assert(vim.uv.fs_rename(tmp, path))
    saved = lines
  end
  api.nvim_create_autocmd({ "BufWinLeave", "VimLeavePre" }, { buffer = buf, callback = save })
  return save
end

function M.open(path, new_tab, number, file)
  path = vim.uv.fs_realpath(path) or path
  local url = "duckdb:" .. path
  local prefix = "grip://duckdb/" .. fn.sha256(url) .. "/"
  if not file then
    number = number or 1
    while fn.bufnr(prefix .. number .. "$") ~= -1 do number = number + 1 end
  end
  local data, err = query([[SELECT table_schema, table_name FROM information_schema.tables
    WHERE table_catalog = current_database() ORDER BY 1, 2]], url, true)
  if not data then
    local msg = "无法打开 DuckDB：" .. (err or path)
    if not new_tab then return fill(0, vim.split(msg, "\n")) end
    return vim.notify(msg, vim.log.levels.ERROR)
  end
  if file then
    vim.cmd.tabedit({ args = { file }, magic = { file = false, bar = false } })
  elseif new_tab then
    vim.cmd.tabnew()
  end
  local editor, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
  local title = fn.fnamemodify(file or path, ":t")
  local save
  local previous = { db = vim.b.db, dialect = vim.b.sql_dialect, title = vim.b.sql_tab_name }
  if not file then
    if number > 1 then title = title .. " · 查询 " .. number end
    vim.bo.buftype, vim.bo.bufhidden, vim.bo.modifiable = "nofile", "wipe", true
    vim.bo.swapfile, vim.bo.undofile = false, false
    api.nvim_buf_set_name(editor, prefix .. number)
    save = draft(editor, number > 1 and url .. "#" .. number or url)
  end
  vim.b.db, vim.b.sql_dialect = url, "duckdb"
  vim.b.sql_tab_name, vim.b.duckdb_title = title, title
  vim.t.duckdb_editor = editor
  vim.bo.filetype = "sql"
  vim.wo.winbar = " SQL · " .. fn.strtrans(title):gsub("%%", "%%%%") .. "   Ctrl-Enter 执行   K 帮助"
  if not file then navigation(editor) end
  local tables = panel("表与视图 · 回车预览", "topleft 26vnew")
  vim.wo.winfixwidth = true
  local names, refs = {}, {}
  local function quote(s) return '"' .. s:gsub('"', '""') .. '"' end
  for i, row in ipairs(data.rows) do
    names[i] = (row[1] == "main" and "" or row[1] .. ".") .. row[2]
    refs[i] = quote(row[1]) .. "." .. quote(row[2])
  end
  fill(tables, #names > 0 and names or { "（暂无表）" })
  api.nvim_set_current_win(win)
  local results = panel("查询结果", "belowright new")
  fill(results, { "在左侧按回车预览表，或在 SQL 编辑区按 Ctrl-Enter 执行。" })
  api.nvim_set_current_win(win)

  local function show(sql, conn)
    local result, message = query(sql, conn)
    if not api.nvim_buf_is_valid(results) then
      api.nvim_set_current_win(win)
      results = panel("查询结果", "belowright new")
      api.nvim_set_current_win(win)
    end
    local lines
    if not result then
      lines = vim.split("查询失败 · " .. message, "\n")
    elseif sql:lower():match("^%s*explain%s") and result.rows[1] then
      lines = vim.split(result.rows[1][2], "\n")
    else
      lines = render(result)
      table.insert(lines, ("共显示 %d 行%s"):format(#result.rows, result.truncated and "（已截断）" or ""))
    end
    fill(results, lines)
    local target = fn.bufwinid(results)
    if target ~= -1 then api.nvim_win_set_cursor(target, { 1, 0 }) end
  end
  local function run(sql)
    if sql:find("%S") then bind.open(vim.trim(sql), url, show) end
  end
  local mappings = {}
  local function map(buf, mode, key, action, desc)
    if file and buf == editor then
      for _, m in ipairs(type(mode) == "table" and mode or { mode }) do
        local old = fn.maparg(key, m, false, true)
        mappings[#mappings + 1] = { m, key, old.buffer == 1 and old or nil }
      end
    end
    vim.keymap.set(mode, key, action, { buffer = buf, desc = desc, silent = true })
  end
  map(tables, "n", "<CR>", function()
    local ref = refs[fn.line(".")]
    if ref then show("SELECT * FROM " .. ref .. " LIMIT 200", url) end
  end, "预览表")
  map(tables, "n", "i", function()
    local ref = refs[fn.line(".")]
    if not ref then return end
    api.nvim_set_current_win(win)
    local row = fn.line(".")
    api.nvim_buf_set_lines(editor, row, row, false, { "SELECT * FROM " .. ref .. " LIMIT 200;" })
    api.nvim_win_set_cursor(win, { row + 1, 0 })
  end, "插入查询")
  map(editor, { "n", "i" }, "<C-CR>", function() vim.cmd.stopinsert(); run(statement()) end, "执行当前 SQL")
  map(editor, "n", "<leader>dqe", function() run("EXPLAIN " .. statement()) end, "查看执行计划")
  local function selected(plan)
    local selection = require("editor.selection")
    local lines = selection.read(true)
    if lines then
      selection.leave()
      run((plan and "EXPLAIN " or "") .. table.concat(lines, "\n"))
    end
  end
  map(editor, "x", "<leader>dqe", function() selected(true) end, "查看选区执行计划")
  map(editor, "x", "<C-CR>", selected, "执行选中 SQL")
  map(editor, "x", "<leader>dr", selected, "执行选中 SQL")
  local function new_query() M.open(path, true, 2) end
  map(editor, "n", "<leader>dqr", function() run(statement()) end, "执行当前 SQL")
  map(editor, "x", "<leader>dqr", selected, "执行选中 SQL")
  map(editor, "n", "<leader>dqf", "<cmd>Format<cr>", "格式化 SQL")
  map(editor, "x", "<leader>dqf", function() require("database.actions").format(true) end, "格式化选区")
  map(editor, "n", "<leader>dqn", new_query, "新建查询标签")
  map(editor, "n", "<leader>dn", new_query, "新建查询标签")
  map(editor, "n", "q", "<cmd>quit<cr>", "关闭查询和面板")
  for _, buf in ipairs({ tables, editor, results }) do
    map(buf, "n", "K", function()
      vim.notify("表列表  回车预览 · i 插入查询\nSQL  Ctrl-Enter 执行 · 空格 d f 格式化 · 空格 d q e 计划\n空格 d q n 新查询 · Ctrl-h/j/k/l 切换窗口 · 编辑区 q 关闭", vim.log.levels.INFO)
    end, "DuckDB 帮助")
  end
  -- 清理这一组面板时保留其他查询标签和它们各自的结果。
  local function close_panels()
    if save then save() end
    for _, id in ipairs(api.nvim_tabpage_list_wins(0)) do
      local buf = api.nvim_win_get_buf(id)
      if buf == tables or buf == results or vim.b[buf].dm_auto_owner == editor then
        api.nvim_win_close(id, false)
      end
    end
  end
  local quit = api.nvim_create_autocmd("QuitPre", { buffer = editor, callback = close_panels })
  api.nvim_create_autocmd("BufWinLeave", { buffer = editor, once = true, callback = function()
    if file then
      api.nvim_del_autocmd(quit)
      api.nvim_buf_call(editor, function()
        vim.b.db, vim.b.sql_dialect = previous.db, previous.dialect
        vim.b.sql_tab_name, vim.b.duckdb_title = previous.title, nil
        for _, item in ipairs(mappings) do
          pcall(vim.keymap.del, item[1], item[2], { buffer = editor })
          if item[3] then fn.mapset(item[1], false, item[3]) end
        end
      end)
    end
    local tab = api.nvim_get_current_tabpage()
    if vim.t[tab].duckdb_editor == editor then vim.t[tab].duckdb_editor = nil end
    vim.schedule(function()
      for _, buf in ipairs({ tables, results }) do
        if api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, { force = false }) end
      end
    end)
  end })
end

return M
