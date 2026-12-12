-- 从达梦日志的 PARAMS 记录恢复参数边界，保留多行值。复制选区和提取到分屏共用解析规则。
local M = {}
local header = "PARAMS%s*%(%s*SEQNO%s*,%s*TYPE%s*,%s*DATA%s*%)%s*=%s*{%s*"
local nonblank = vim.regex([=[[^[:space:]]]=])
local params_start = vim.regex([=[\C^[[:space:]]*PARAMS[[:space:]]*(]=])

function M.matches(buf)
  -- 在缓冲区内检查首个非空行，保存时不把日志或超长行复制到 Lua。
  for row = 0, vim.api.nvim_buf_line_count(buf) - 1 do
    if nonblank:match_line(buf, row) then return params_start:match_line(buf, row) ~= nil end
  end
  return false
end

function M.parse(text, allow_prefix, typed_null)
  local values = {}
  local pos = 1
  -- 仅在当前位置匹配成功时移动游标，便于在解析引号值和普通值之间切换。
  local function consume(pattern)
    local _, last = text:find("^" .. pattern, pos)
    if not last then return false end
    pos = last + 1
    return true
  end

  consume("%s*")
  while pos <= #text do
    -- 仅在记录起点跳过日志前缀，保留参数值内看似日志头的文本。
    if not consume(allow_prefix and ("[^\n]-" .. header) or header) then return end
    repeat
      if not consume("%(%s*%d+%s*,%s*[%w_]+%s*,%s*") then return end
      local start = pos
      local value
      if consume("'") then
        while true do
          local quote = text:find("'", pos, true)
          if not quote then return end
          pos = quote + 1
          if not consume("'") then break end
        end
        value = text:sub(start + 1, pos - 2):gsub("''", "'")
      else
        local close = text:find(")", pos, true)
        if not close then return end
        value = vim.trim(text:sub(start, close - 1))
        if typed_null and value:upper() == "NULL" then value = vim.NIL end
        pos = close
      end
      if not consume("%s*%)%s*") then return end
      values[#values + 1] = value
    until not consume(",%s*")
    if not consume("}%s*") then return end
  end
  return #values > 0 and values or nil
end

function M.copy_selection()
  local selection = require("editor.selection")
  local lines = selection.read(true)
  if not lines then return end
  local values = M.parse(table.concat(lines, "\n"), true)
  if not values then
    vim.notify("请选择完整的达梦 PARAMS 记录", vim.log.levels.WARN)
    return
  end
  vim.fn.setreg("+", table.concat(values, "\n"))
  selection.leave()
  vim.notify(("已复制 %d 个达梦参数"):format(#values))
end

function M.extract(buf)
  local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  local values = M.parse(text)
  if not values then
    return "未提取：请检查完整的 PARAMS(SEQNO, TYPE, DATA) 记录", vim.log.levels.WARN
  end
  local output = table.concat(values, "\n")
  local result = require("ui.output").open(output)
  vim.b[result].dm_values = M.parse(text, false, true)
  vim.b[result].dm_values_tick = vim.api.nvim_buf_get_changedtick(result)
  vim.fn.setreg("+", output)
  return ("已提取 %d 个达梦参数并复制到剪贴板"):format(#values), vim.log.levels.INFO
end

return M
