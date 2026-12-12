-- 为 Grip 的 DuckDB、PostgreSQL 和 Oracle 连接提供 blink 候选及参数提示。达梦保留独立的语言服务。
-- Each worker owns a single connection's in-memory catalog. It never executes editor text.
local M = {}
local api = vim.api
local workers, seq, hint = {}, 0, nil
local ns = api.nvim_create_namespace("GripSignature")
local function connection()
  if not vim.tbl_contains({ "sql", "plsql" }, vim.bo.filetype) then
    return
  end
  local db = require("dadbod-grip.db")
  local url = db.resolved_url(db.get_url())
  local kind = require("database.placeholders").kind(url)
  if kind and kind ~= "dameng" then
    return url, kind
  end
end

-- 先换掉回调表再逐个结束请求，避免回调新建的请求被本轮清理。
local function finish(w)
  local pending = w.pending
  w.pending = {}
  for _, cb in pairs(pending) do
    cb(nil)
  end
end

local function stop(url)
  local w = workers[url]
  if not w then
    return
  end
  workers[url] = nil
  if w.job and w.job > 0 then
    pcall(vim.fn.jobstop, w.job)
  end
  finish(w)
end

-- 每个连接独立启动目录进程。标准输出可能把一行 JSON 拆成多段，保留末尾片段等待下一次读取。
local function start(url, kind)
  -- Keep at most three catalogs alive when cycling through many databases.
  local keys = vim.tbl_keys(workers)
  if #keys >= 3 then
    table.sort(keys, function(a, b)
      return workers[a].used < workers[b].used
    end)
    stop(keys[1])
  end
  local python = vim.fn.stdpath("data") .. "/sql-bind/bin/python"
  local script = vim.fn.stdpath("config") .. "/scripts/grip_complete.py"
  local w = { pending = {}, tail = "", used = vim.uv.now() }
  workers[url] = w
  w.job = vim.fn.jobstart({ python, "-I", "-B", script }, {
    on_stdout = function(_, lines)
      if workers[url] ~= w then
        return
      end
      lines[1] = w.tail .. lines[1]
      w.tail = table.remove(lines)
      for _, line in ipairs(lines) do
        local ok, data = pcall(vim.json.decode, line)
        if ok and data.ready then
          w.ready = true
        end
        if ok and data.id and w.pending[data.id] then
          local cb = w.pending[data.id]
          w.pending[data.id] = nil
          cb(data.result)
        end
      end
    end,
    on_exit = function()
      if workers[url] ~= w then
        return
      end
      w.failed = true
      finish(w)
      vim.notify(
        kind
          .. " 补全目录读取失败，请先连接或执行查询，再用 :GripRefreshCompletion 刷新",
        vim.log.levels.WARN
      )
    end,
  })
  if w.job <= 0 then
    w.failed = true
    return w
  end
  require("database.bound_query").send_catalog_connection(w.job, url, kind)
  vim.defer_fn(function()
    if workers[url] == w and not w.ready and not w.failed then
      pcall(vim.fn.jobstop, w.job)
    end
  end, 30000)
  return w
end

-- 随请求记录连接、缓冲区和修改版本，迟到的响应不能显示在另一份 SQL 上。
local function request(signature, callback)
  local url, kind = connection()
  if not url then
    callback(nil)
    return
  end
  local w = workers[url] or start(url, kind)
  if w.failed then
    callback(nil)
    return
  end
  w.used = vim.uv.now()
  local buf = api.nvim_get_current_buf()
  local row, col = unpack(api.nvim_win_get_cursor(0))
  local first = math.max(0, row - 301)
  local lines = api.nvim_buf_get_lines(buf, first, row + 300, false)
  local index = row - first
  local line = lines[index]
  local before = table.concat(lines, "\n", 1, index - 1) .. "\n" .. line:sub(1, col)
  local after = line:sub(col + 1) .. "\n" .. table.concat(lines, "\n", index + 1)
  seq = seq + 1
  local id = seq
  local tick = vim.b.changedtick
  w.pending[id] = function(result)
    if api.nvim_get_current_buf() ~= buf or tick ~= vim.b.changedtick or connection() ~= url then
      callback(nil)
      return
    end
    callback(type(result) == "table" and result or nil)
  end
  vim.fn.chansend(
    w.job,
    vim.json.encode({ id = id, before = before, after = after, signature = signature }) .. "\n"
  )
  return function()
    w.pending[id] = nil
  end
end

function M.new()
  return M
end
function M:enabled()
  return connection() ~= nil
end
function M:get_trigger_characters()
  return { "." }
end
function M:get_completions(_, callback)
  return request(false, function(items)
    callback({ items = items or {}, is_incomplete_forward = true, is_incomplete_backward = true })
  end)
end

local function hide()
  if hint and api.nvim_win_is_valid(hint) then
    api.nvim_win_close(hint, true)
  end
  hint = nil
end

-- 参数索引从零开始，Lua 列表从一开始。高亮范围使用实际显示文本的字节偏移。
function M.signature()
  hide()
  local pos, tick = api.nvim_win_get_cursor(0), vim.b.changedtick
  request(true, function(s)
    if
      not s
      or not s.args
      or tick ~= vim.b.changedtick
      or not vim.deep_equal(pos, api.nvim_win_get_cursor(0))
    then
      return
    end
    local text, start, finish = s.name .. "("
    for i, arg in ipairs(s.args) do
      if i > 1 then
        text = text .. ", "
      end
      if i == s.index + 1 then
        start, finish = #text, #text + #arg
      end
      text = text .. arg
    end
    text = text .. ")" .. (s.ret ~= "" and " → " .. s.ret or "")
    hide()
    local buf
    local lines = { text }
    if s.doc and s.doc ~= "" then
      lines[#lines + 1] = ""
      vim.list_extend(lines, vim.split(s.doc, "\n", { plain = true }))
    end
    buf, hint = vim.lsp.util.open_floating_preview(lines, "plaintext", {
      max_height = 8,
      border = "rounded",
      focusable = false,
      anchor_bias = "above",
      max_width = 100,
      close_events = { "CursorMovedI", "CursorMoved", "InsertLeave", "BufLeave" },
    })
    if start then
      api.nvim_buf_set_extmark(
        buf,
        ns,
        0,
        start,
        { end_col = finish, hl_group = "LspSignatureActiveParameter" }
      )
    end
  end)
end

function M.reset()
  hide()
  for _, url in ipairs(vim.tbl_keys(workers)) do stop(url) end
end

function M.setup()
  local group = api.nvim_create_augroup("GripCompletion", { clear = true })
  api.nvim_create_autocmd({ "TextChangedI", "TextChangedP" }, {
    group = group,
    callback = function()
      if not connection() then
        return
      end
      if api.nvim_get_current_line():sub(1, api.nvim_win_get_cursor(0)[2]):match("[(),]$") then
        M.signature()
      end
    end,
  })
  api.nvim_create_autocmd("InsertEnter", {
    group = group,
    callback = function()
      local url, kind = connection()
      if url and not workers[url] then
        start(url, kind)
      end
    end,
  })
  api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.reset })
  api.nvim_create_user_command("GripRefreshCompletion", function()
    local url, kind = connection()
    if not url then
      return vim.notify("请选择 DuckDB、PostgreSQL 或 Oracle 连接")
    end
    stop(url)
    start(url, kind)
  end, {})
end

-- 首次读取目录可能早于用户登录，认证成功后清掉失败记录，让下次补全重新加载。
function M.authenticated(url)
  if workers[url] and workers[url].failed then
    stop(url)
  end
end
return M
