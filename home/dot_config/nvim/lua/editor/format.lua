-- 按内容和文件类型分派到达梦参数、SQL 或语言服务器。手动格式化与保存前格式化共享入口。
local M = {}
local api, levels = vim.api, vim.log.levels
local database = require("database.actions")
local dm_params = require("database.dm_params")
local snapshot = require("editor.buffer").snapshot
local method = "textDocument/formatting"

-- 同一个缓冲区可能挂了多个 LSP，避免依次格式化覆盖前一个客户端的结果。
local function formatter(buf)
  local clients = vim.lsp.get_clients({ bufnr = buf, method = method })
  if #clients <= 1 then return clients[1] end
  local server = require("language.tools.servers").explicit[vim.bo[buf].filetype]
  table.sort(clients, function(a, b)
    if a.name == b.name then return a.id < b.id end
    if server and (a.name == server.name or b.name == server.name) then return a.name == server.name end
    return a.name < b.name
  end)
  return clients[1]
end

-- 等待服务响应时缓冲区可能已变化，应用格式化结果前需再次检查。
local function format_lsp(buf)
  local client = formatter(buf)
  if not client then return "已跳过：没有已连接且支持格式化的 LSP", levels.WARN end
  local unchanged = snapshot(buf)
  local params = api.nvim_buf_call(buf, function() return vim.lsp.util.make_formatting_params() end)
  local reply, err = client:request_sync(method, params, 5000, buf)
  if not reply or reply.err then
    local reason = reply and reply.err.message or err or "未收到响应"
    return ("格式化失败（%s）：%s"):format(client.name, reason), levels.ERROR
  end
  if not unchanged() or not vim.bo[buf].modifiable then return "缓冲区已变化，已取消格式化", levels.WARN end
  local edits = reply.result
  if not edits or edits == vim.NIL or #edits == 0 then
    return "格式化完成，无需修改（" .. client.name .. "）", levels.INFO
  end
  vim.lsp.util.apply_text_edits(edits, buf, client.offset_encoding)
  return "格式化成功，已应用修改（" .. client.name .. "）", levels.INFO
end

local function format_buffer(buf, manual)
  if not manual and vim.bo[buf].filetype == "bigfile" then
    return "大文件已跳过自动格式化", levels.INFO
  end
  if dm_params.matches(buf) then
    if manual then return dm_params.extract(buf) end
    return "已保留达梦参数日志，可用 :Format 提取", levels.INFO
  end
  if not vim.bo[buf].modifiable then return "当前缓冲区不可修改", levels.WARN end
  if database.supports(buf) then return database.format_buffer(buf) end
  return format_lsp(buf)
end

function M.run(buf, manual)
  if buf == 0 then buf = api.nvim_get_current_buf() end
  local ok, message, level = pcall(format_buffer, buf, manual)
  if not ok then return { message = "格式化失败：" .. tostring(message), level = levels.ERROR } end
  return { message = message, level = level }
end

function M.notify(buf, title, result)
  local name = api.nvim_buf_is_valid(buf) and vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t") or ""
  vim.notify(result.message, result.level, { title = name == "" and title or title .. " · " .. name })
end

function M.command()
  local buf = api.nvim_get_current_buf()
  local result = M.run(buf, true)
  M.notify(buf, result.level == levels.ERROR and "✖ 格式化失败" or "格式化", result)
end

return M
