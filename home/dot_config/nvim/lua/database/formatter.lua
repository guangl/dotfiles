-- 格式化器只接收 SQL 文本和方言。进程失败、超时或输出为空时返回错误，避免用空结果覆盖原文。
-- 只处理 SQL 文本，缓冲区的读取和写回由 database.actions 负责。
local M = {}
-- 把问号作为自定义绑定参数交给格式化器，防止重排时误改占位符。
local config = vim.json.encode({ paramTypes = { custom = { { regex = "[?]" } } } })

function M.run(sql, dialect)
  if vim.fn.executable("sql-formatter") ~= 1 then return nil, "找不到 sql-formatter" end
  local args = { "sql-formatter", "-l", dialect, "-c", config }
  local result = vim.system(args, { stdin = sql, text = true }):wait(5000)
  if result.code ~= 0 or (result.signal or 0) ~= 0 then
    local err = vim.trim(result.stderr or "")
    return nil, err ~= "" and err or "格式化失败或超时"
  end
  local output = (result.stdout or ""):gsub("\n$", "")
  if not output:find("%S") then return nil, "SQL 格式化结果为空，已保留原文" end
  return vim.split(output, "\n", { plain = true })
end

return M
