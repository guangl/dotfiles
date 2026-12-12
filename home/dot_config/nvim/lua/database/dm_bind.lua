-- 管理参数分屏的生命周期。参数按驱动要求排列，提交时核对原查询和连接，避免把旧参数用于新语句。
local api = vim.api
local M = {}

local markers = require("database.placeholders")
function M.count(sql)
  return markers.scan(sql, "dameng")
end

local function available(buf)
  return buf and api.nvim_buf_is_loaded(buf) and
    (vim.bo[buf].buftype == "" or vim.bo[buf].buftype == "nofile")
end

function M.values(n, buf)
  buf = buf or vim.b.dm_param_buf
  if not available(buf) then return nil, "请在 SQL 窗口按空格 d p 选择 SQL 参数 Buffer" end
  local values
  if vim.b[buf].dm_values_tick == api.nvim_buf_get_changedtick(buf) then
    values = vim.b[buf].dm_values
  else
    local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    local first = vim.iter(lines):find(function(line) return line:find("%S") end)
    if first and first:find("PARAMS%s*%(%s*SEQNO") then
      values = require("database.dm_params").parse(table.concat(lines, "\n"), true, true)
      if not values then return nil, "参数 Buffer 需要完整的达梦 PARAMS 记录" end
    else
      values = lines
      for i, v in ipairs(values) do
        if v == [[\N]] then values[i] = vim.NIL end
      end
    end
  end
  if #values ~= n then
    return nil, ("SQL 需要 %d 个参数，Buffer #%d 有 %d 个。空格 d p 可重新选择"):format(n, buf, #values)
  end
  return values
end

function M.choose(run)
  local owner = api.nvim_get_current_buf()
  local unchanged = require("editor.buffer").snapshot(owner)
  local buffers = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if buf ~= owner and available(buf) and (vim.bo[buf].buflisted or vim.b[buf].dm_values_tick) then
      table.insert(buffers, buf)
    end
  end
  if #buffers == 0 then return vim.notify("请先打开另一个 Buffer 存放 SQL 参数", vim.log.levels.WARN) end
  vim.ui.select(buffers, {
    prompt = "选择 SQL 参数 Buffer",
    format_item = function(buf)
      local name = api.nvim_buf_get_name(buf)
      if name ~= "" then name = vim.fn.fnamemodify(name, ":~:.") end
      if name == "" then name = vim.b[buf].dm_values_tick and "达梦参数" or "未命名" end
      return ("#%d  %s  (%d 行)"):format(buf, name, api.nvim_buf_line_count(buf))
    end,
  }, function(buf)
    if not buf then return end
    if not unchanged() or not available(buf) or api.nvim_get_current_buf() ~= owner then
      return vim.notify("SQL 窗口或参数 Buffer 已变化，请重新选择", vim.log.levels.WARN)
    end
    vim.b.dm_param_buf = buf
    if run then run() else vim.notify("SQL 参数来源为 Buffer #" .. buf) end
  end)
end

local function warn(message) vim.notify(message, vim.log.levels.WARN, { title = "SQL 参数" }) end

-- 参数只按连接和语句恢复，文件名中不包含连接信息和 SQL 原文。
-- 自动记忆的参数按连接和查询隔离。参数文件含明文值，写入时限制访问权限。
local function save_params(buf)
  local path = vim.b[buf].dm_param_path
  local tick = api.nvim_buf_get_changedtick(buf)
  if not path or tick == vim.b[buf].dm_saved_tick then return end
  local ok, err = pcall(function()
    vim.fn.mkdir(vim.fs.dirname(path), "p", 448)
    local fd, tmp = assert(vim.uv.fs_mkstemp(path .. ".XXXXXX"))
    vim.uv.fs_close(fd)
    local written = pcall(function()
      assert(vim.fn.writefile(api.nvim_buf_get_lines(buf, 0, -1, false), tmp) == 0)
      assert(vim.uv.fs_rename(tmp, path))
    end)
    if not written then vim.uv.fs_unlink(tmp); error("无法写入参数") end
    vim.b[buf].dm_saved_tick = tick
  end)
  if not ok then warn("参数未保存：" .. tostring(err)) end
end

local function load_params(buf, sql, url)
  local path = vim.fn.stdpath("state") .. "/sql-params/" .. vim.fn.sha256(url .. "\n" .. sql)
  if vim.b[buf].dm_param_path == path then return end
  save_params(buf)
  local exists = vim.fn.filereadable(path) == 1
  local lines = exists and vim.fn.readfile(path) or { "" }
  local undo = vim.bo[buf].undolevels
  vim.bo[buf].undolevels = -1
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].undolevels = undo
  vim.b[buf].dm_param_path = path
  vim.b[buf].dm_saved_tick = api.nvim_buf_get_changedtick(buf)
  vim.b[buf].dm_empty_tick = not exists and vim.b[buf].dm_saved_tick or nil
end

local function edit_params(sql, url, n, run, ready)
  local owner, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
  local unchanged = require("editor.buffer").snapshot(owner)
  local buf = vim.b.dm_param_buf
  local width = math.min(32, math.max(18, math.floor(api.nvim_win_get_width(win) * 0.36)))
  if not available(buf) then
    vim.cmd("rightbelow vertical " .. width .. "new")
    buf = api.nvim_get_current_buf()
    local bo = vim.bo[buf]
    bo.buftype, bo.bufhidden, bo.swapfile, bo.undofile = "nofile", "wipe", false, false
    bo.buflisted = false
    vim.b[owner].dm_param_buf = buf
    vim.b.dm_auto_owner = owner
    api.nvim_create_autocmd({ "BufWinLeave", "VimLeavePre" }, {
      buffer = buf, callback = function() save_params(buf) end,
    })
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "关闭 SQL 参数" })
    vim.keymap.set("n", "<C-h>", "<cmd>wincmd h<cr>", { buffer = buf, desc = "返回 SQL 编辑区" })
  elseif not ready then
    local target = vim.fn.bufwinid(buf)
    if target == -1 then
      vim.cmd("rightbelow vertical " .. width .. "split")
      api.nvim_win_set_buf(0, buf)
    else
      api.nvim_set_current_win(target)
    end
  end

  if not ready then
    vim.b[buf].dm_query = nil
    load_params(buf, sql, url)
  end
  -- 离开插入模式和显式提交可能先后触发，同一轮参数只能提交一次。
  local function submit()
    if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win) ~= owner
      or not unchanged() or vim.b[owner].dm_param_buf ~= buf then
      return warn("原 SQL 窗口、内容或参数来源已变化，请回到 SQL 重新执行")
    end
    if vim.b[buf].dm_empty_tick == api.nvim_buf_get_changedtick(buf) then
      return warn("请先输入参数，NULL 请填 \\N")
    end
    save_params(buf)
    local values, err = M.values(n, buf)
    if not values then return warn(err) end
    api.nvim_set_current_win(win)
    if require("dadbod-grip.db").get_url() ~= url then
      return warn("连接已变化，请重新执行 SQL")
    end
    vim.b[buf].dm_query, vim.b[buf].dm_url = sql, url
    run(sql, url)
  end
  vim.keymap.set("n", "<CR>", submit, { buffer = buf, desc = "执行参数化 SQL" })
  vim.keymap.set("n", "<C-s>", submit, { buffer = buf, desc = "执行参数化 SQL" })
  vim.keymap.set("i", "<C-s>", "<Esc>", { buffer = buf, desc = "完成参数输入" })
  local group = api.nvim_create_augroup("SQLParamInput", { clear = false })
  api.nvim_clear_autocmds({ group = group, buffer = buf })
  vim.b[buf].dm_input_id = api.nvim_create_autocmd("InsertLeave", {
    group = group, buffer = buf,
    callback = function(event)
      -- 等模式切换结束后再切窗口，跳过离开窗口或切换语句引起的事件。
      vim.schedule(function()
        if vim.v.exiting == vim.NIL and api.nvim_win_is_valid(win)
          and api.nvim_get_current_buf() == buf and vim.fn.mode() == "n"
          and vim.b[buf].dm_input_id == event.id then
          submit()
        end
      end)
    end,
  })
  if ready then return run(sql, url) end
  vim.wo.winbar = (" 参数 × %d · Esc 完成"):format(n)
  vim.wo.winfixwidth = true
  vim.wo.number, vim.wo.relativenumber = true, false
  vim.cmd.startinsert()
end

function M.open(sql, url, run)
  url = url or require("dadbod-grip.db").get_url()
  run = run or require("dadbod-grip").open
  local kind = markers.kind(url)
  if kind then
    local n, err = markers.scan(sql, kind)
    if not n then return warn(err) end
    local buf = vim.b.dm_param_buf
    if n > 0 and (not available(buf) or vim.b[buf].dm_auto_owner == api.nvim_get_current_buf()) then
      local ready = available(buf) and vim.b[buf].dm_empty_tick ~= api.nvim_buf_get_changedtick(buf)
        and vim.b[buf].dm_query == sql and vim.b[buf].dm_url == url and M.values(n) ~= nil
      return edit_params(sql, url, n, run, ready)
    end
  end
  return run(sql, url)
end

return M
