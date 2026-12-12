-- 在 Grip 适配器和 Python 驱动之间传递查询与参数。按连接地址缓存密码，避免不同用户或服务串用凭据。
local markers = require("database.placeholders")
local bind = require("database.dm_bind")
-- Grip 适配器长期持有模块引用。重载时沿用已有会话，不把密码放入全局配置。
local state = ...
local passwords = type(state) == "table" and state or {}
local M = {}

function M.reload(file)
  return assert(loadfile(file))(passwords)
end

local function execute(req)
  local python = vim.fn.stdpath("data") .. "/sql-bind/bin/python"
  if vim.fn.executable(python) == 0 then return nil, "请按 README 安装 SQL 绑定驱动" end
  local script = vim.fn.stdpath("config") .. "/scripts/sql_bind.py"
  local result = vim.system({ python, "-I", "-B", script }, {
    stdin = vim.json.encode(req), text = true, timeout = 30000,
  }):wait()
  if result.code ~= 0 then return nil, result.code == 124 and "SQL 查询超时" or "SQL 驱动启动失败" end
  local ok, data = pcall(vim.json.decode, result.stdout)
  if not ok then return nil, "SQL 结果解析失败" end
  if data.error then return nil, data.error end
  return data
end

-- Keep credentials on the worker stdin, never in command arguments or buffer variables.
function M.send_catalog_connection(job, url, kind)
  vim.fn.chansend(job, vim.json.encode({ url = url, kind = kind, password = passwords[url] }) .. "\n")
end

function M.query(sql, url, opts, fallback)
  local kind = markers.kind(url)
  local n, query = markers.scan(sql, kind)
  if not n then return nil, query end
  local workspace = kind == "duckdb" and opts and opts.workspace
  -- 无参数时保留原驱动的执行路径。DuckDB 工作区需要额外的只读检查，继续走 Python。
  if n == 0 and fallback and not workspace then return fallback(sql, url, opts) end
  if not workspace and not query:lower():match("^%s*select%f[%W]") and not query:lower():match("^%s*with%f[%W]") then
    return nil, "仅支持 SELECT 或 WITH 查询"
  end
  local values, err = {}
  if n > 0 then
    values, err = bind.values(n)
    if not values then return nil, err end
  end
  local req = { kind = kind, url = url, sql = query, values = values, password = passwords[url] }
  if workspace then req.workspace, req.catalog = true, opts.catalog end
  local result, message = execute(req)
  -- 只有驱动明确请求凭据才弹出隐藏输入框，取消时不重试查询。
  if result and result.prompt then
    local ok, password = pcall(vim.fn.inputsecret, kind .. " 密码：")
    if not ok or not password or password == "" then return nil, "已取消连接" end
    req.password = password
    result, message = execute(req)
  end
  if not result then
    passwords[url] = nil
    return nil, message
  end
  passwords[url] = req.password
  require("database.completion").authenticated(url)
  if result.truncated then vim.notify("仅返回前 200 行", vim.log.levels.WARN) end
  result.primary_keys = {}
  return result
end

function M.ping(url)
  local result, err = M.query("SELECT 1 FROM DUAL", url)
  return result ~= nil, err
end

function M.list_tables(url)
  local result, err = M.query([[SELECT OBJECT_NAME, LOWER(OBJECT_TYPE) FROM USER_OBJECTS
    WHERE OBJECT_TYPE IN ('TABLE', 'VIEW') ORDER BY 1]], url)
  if not result then return nil, err end
  return vim.tbl_map(function(row) return { name = row[1], type = row[2] } end, result.rows)
end

function M.get_column_info() return {} end
function M.get_primary_keys() return {} end
function M.execute() return nil, "Oracle 仅支持查询" end

return M
