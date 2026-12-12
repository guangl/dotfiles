-- SQL 命令和快捷键共用这里的入口。执行选区和格式化走不同路径，格式化不会向数据库提交语句。
local api, levels = vim.api, vim.log.levels
local selection = require("editor.selection")
local encoding = require("files.encoding")
local formatter = require("database.formatter")
local snapshot = require("editor.buffer").snapshot

local M = { filetypes = { "sql", "mysql", "plsql" } }
local count = 0

local function warn(text) vim.notify(text, levels.WARN, { title = "SQL" }) end

function M.supports(buf)
  return vim.tbl_contains(M.filetypes, vim.bo[buf].filetype)
end

function M.new()
  vim.cmd.tabnew()
  count = count + 1
  vim.b.sql_tab_name = "查询 " .. count
  vim.bo.filetype = "sql"
end

-- 只读取当前可视选区，所选语句的参数处理由绑定模块接管。
function M.run_selection()
  local lines = selection.read(true)
  if not lines then return end
  selection.leave()
  require("database.dm_bind").open(table.concat(lines, "\n"))
end

-- 所有入口在交给外部程序前统一检查编码，避免非法字节被转换为替代字符。
function M.format_lines(buf, sql)
  local err = encoding.check_utf8(buf, sql, "待格式化的 SQL")
  if err then return nil, err end
  local dialect = vim.b[buf].sql_dialect or (M.supports(buf) and vim.bo[buf].filetype or "sql")
  return formatter.run(sql, dialect)
end

-- 前两个返回值供 :Format 和保存提示使用，快捷键只在未能格式化时提示。
function M.format_buffer(buf)
  if buf == 0 then buf = api.nvim_get_current_buf() end
  if not vim.bo[buf].modifiable then return "当前缓冲区不可修改", levels.WARN end
  local unchanged = snapshot(buf)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  local sql = table.concat(lines, "\n")
  if not sql:find("%S") then return "SQL 为空", levels.INFO end
  local result, err = M.format_lines(buf, sql)
  if not result then return err, levels.ERROR end
  if not unchanged() or not vim.bo[buf].modifiable then return "缓冲区已变化，已取消格式化", levels.WARN end
  if vim.deep_equal(lines, result) then return "格式化完成，无需修改", levels.INFO, true end
  api.nvim_buf_set_lines(buf, 0, -1, false, result)
  return "SQL 格式化成功", levels.INFO, true
end

local function format_selection(lines)
  local sql = table.concat(lines, "\n")
  local core = vim.trim(sql)
  if core == "" then return warn("SQL 为空") end
  local result, err = M.format_lines(api.nvim_get_current_buf(), core)
  if not result then return warn(err) end
  if #core == #sql then return result end
  -- 选区两端的空白可能是与外侧 SQL 之间唯一的分隔符。
  local first = sql:find("%S")
  local text = sql:sub(1, first - 1) .. table.concat(result, "\n") .. sql:sub(first + #core)
  return vim.split(text, "\n", { plain = true })
end

function M.format(visual)
  local buf = api.nvim_get_current_buf()
  if not M.supports(buf) then return warn("请先打开 SQL 编辑区") end
  if visual then return selection.replace(format_selection) end
  local message, _, ok = M.format_buffer(buf)
  if not ok then warn(message) end
end

return M
