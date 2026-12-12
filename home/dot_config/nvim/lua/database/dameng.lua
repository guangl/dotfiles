-- 通过本机 nvim-dameng 驱动执行达梦查询。密码和 SQL 走标准输入，主机、端口和用户名单独传递。
local M = {}
local passwords = {}

local function prompt_password(url)
  local ok, value = pcall(vim.fn.inputsecret, "达梦密码 " .. url:sub(10) .. "：")
  if not ok or not value or value == "" then return nil, "已取消达梦连接" end
  if value:find("[\r\n%z]") then return nil, "密码不能包含换行或 NUL" end
  return value
end

function M.query(sql, url)
  local user, host, port = url:match("^dameng://([%w_]+)@([%w%.%-]+):(%d+)$")
  if not user then return nil, "需要 dameng://用户名@主机:端口" end
  local cmd = { vim.fn.stdpath("data") .. "/bin/nvim-dameng" }
  local bind = require("database.dm_bind")
  local n, query, order = require("database.placeholders").scan(sql, "dameng")
  if not n then return nil, query end
  if n > 0 then
    local values, err = bind.values(n)
    if not values then return nil, err end
    cmd[2] = "--bind"
    -- 同一占位符可能多次出现，按语句中的出现顺序重新排列绑定值。
    local params = {}
    for i, row in ipairs(order) do params[i] = values[row] end
    sql = vim.json.encode({ query, params })
  end
  local adapters = require("dadbod-grip.adapters")
  local password = passwords[url]
  if not password then
    local value, message = prompt_password(url)
    if not value then return nil, message end
    password = value
  end
  local out, err, code = adapters.run_cmd(cmd,
    adapters.configured_timeout(30000), {
      env = { DM_HOST = host, DM_PORT = port, DM_USER = user },
      stdin = password .. "\n" .. sql,
    })
  -- 本次连接或查询失败后清除缓存，下一次连接可以重新输入密码。
  if code ~= 0 then
    passwords[url] = nil
    return nil, code == 124 and "达梦查询超时" or vim.trim(err)
  end
  local ok, result = pcall(vim.json.decode, out)
  if not ok then return nil, "达梦结果解析失败" end
  passwords[url] = password
  if result.truncated then vim.notify("达梦仅返回前 200 行", vim.log.levels.WARN) end
  result.primary_keys = {}
  return result
end

function M.ping(url)
  local result, err = M.query("SELECT 1 FROM DUAL", url)
  return result ~= nil, err
end

function M.list_tables(url)
  local result, err = M.query([[SELECT TABLE_NAME, 'table' FROM USER_TABLES
    UNION ALL SELECT VIEW_NAME, 'view' FROM USER_VIEWS ORDER BY 1]], url)
  if not result then return nil, err end
  return vim.tbl_map(function(row) return { name = row[1], type = row[2] } end, result.rows)
end

function M.get_column_info(name, url)
  local result, err = M.query([[SELECT COLUMN_NAME, DATA_TYPE, NULLABLE FROM USER_TAB_COLUMNS
    WHERE TABLE_NAME = ']] .. name:gsub("'", "''") .. "' ORDER BY COLUMN_ID", url)
  if not result then return nil, err end
  return vim.tbl_map(function(row)
    return { column_name = row[1], data_type = row[2], is_nullable = row[3] == "Y" and "YES" or "NO",
      column_default = "", constraints = "" }
  end, result.rows)
end

function M.get_primary_keys() return {} end
function M.get_foreign_keys() return {} end
function M.get_referencing_foreign_keys() return {} end
function M.execute() return nil, "达梦连接仅支持 SELECT 查询" end
return M
