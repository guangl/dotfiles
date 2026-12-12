-- 扫描各方言的绑定标记。跳过注释、字符串和带引号的标识符，避免把正文里的问号计作参数。
local M = {}

function M.kind(url)
  local scheme = type(url) == "string" and url:match("^([%w]+):")
  if scheme == "postgres" then return "postgresql" end
  if scheme == "postgresql" or scheme == "oracle" or scheme == "duckdb" or scheme == "dameng" then
    return scheme
  end
end

-- PostgreSQL 的问号也可能是 JSON 运算符，需要结合相邻字符和前一个词判断。
local function json_operator(sql, i)
  if sql:sub(i + 1, i + 1):match("[|&]") or sql:sub(i - 1, i - 1) == "@" then return true end
  local before = sql:sub(1, i - 1):match("(%S+)%s*$") or ""
  if before:match("[%)%]'\"]$") then return true end
  if not before:match("[%w_]$") then return false end
  local word = before:match("([%w_]+)$"):lower()
  return not (" select distinct where when then else and or not as limit offset by returning like ilike is between in having case "):find(" " .. word .. " ", 1, true)
    and sql:find("^%s*['$?%w_]", i + 1) ~= nil
end

-- 只改写占位符。参数值始终通过驱动传递。
function M.scan(sql, kind)
  local pg, ora = kind == "postgresql", kind == "oracle"
  local dm = kind == "dameng"
  local order = dm and {} or nil
  local dollar = pg or kind == "duckdb"
  local pos, start, n, parts, names = 1, 1, 0, {}, {}
  local style
  while pos <= #sql do
    local i = sql:find("[?'\"/%-$:qQ]", pos)
    if not i then break end
    local ch, pair = sql:sub(i, i), sql:sub(i, i + 1)
    local token, mode, key
    pos = i + 1
    if pair == "--" then
      pos = sql:find("[\r\n]", i + 2) or #sql + 1
    elseif pair == "/*" then
      local depth = 1
      pos = i + 2
      while depth > 0 do
        local close = sql:find("*/", pos, true)
        local inner = pg and sql:find("/*", pos, true)
        if not close then pos = #sql + 1; break end
        if inner and inner < close then depth, pos = depth + 1, inner + 2
        else depth, pos = depth - 1, close + 2 end
      end
    elseif (ora or dm) and pair:lower() == "q'" then
      local left = sql:sub(i + 2, i + 2)
      local right = ({ ["["] = "]", ["("] = ")", ["{"] = "}", ["<"] = ">" })[left] or left
      pos = (sql:find(right .. "'", i + 3, true) or #sql) + 2
    elseif ch == "'" or ch == '"' then
      local escape = dollar and ch == "'" and sql:sub(math.max(1, i - 1), i - 1):lower() == "e"
      while pos <= #sql do
        local c = sql:sub(pos, pos)
        if escape and c == "\\" then pos = pos + 2
        elseif c ~= ch then pos = pos + 1
        elseif sql:sub(pos + 1, pos + 1) == ch then pos = pos + 2
        else pos = pos + 1; break end
      end
    elseif ch == "?" and not (pg and json_operator(sql, i)) then
      token, mode = ch, "auto"
    elseif (dollar or dm) and ch == "$" and (i == 1 or not sql:sub(i - 1, i - 1):match("[%w_$]")) then
      local tag = sql:match("^%$[%a_][%w_]*%$", i) or sql:match("^%$%$", i)
      if tag then
        pos = (sql:find(tag, i + #tag, true) or #sql) + #tag
      else
        token, mode = sql:match("^%$%d+", i), "number"
        if not token and not pg then token, mode = sql:match("^%$[%a_][%w_]*", i), "name" end
      end
    elseif dm and ch == ":" and (i == 1 or sql:sub(i - 1, i - 1) ~= ":") then
      token, mode = sql:match("^:[%a_][%w_]*", i), "name"
    elseif ora and ch == ":" then
      token, mode = sql:match("^:%d+", i), "number"
      if not token then token, mode = sql:match("^:[%a_][%w_$#]*", i), "name" end
    end
    if token then
      if style and style ~= mode then return nil, "请在同一条 SQL 中使用同一种占位符" end
      style = mode
      if mode == "number" then
        key = tonumber(token:sub(2))
        if key < 1 or key > 65535 then return nil, "参数序号超出范围" end
      elseif mode == "name" then
        local name = token:sub(2):lower()
        key = names[name] or n + 1
        names[name] = key
      else key = n + 1 end
      -- 达梦驱动按问号出现顺序绑定，记录每个位置应读取的参数行号。
      if dm then order[#order + 1] = key end
      n = math.max(n, key)
      parts[#parts + 1] = sql:sub(start, i - 1)
      parts[#parts + 1] = ora and ":p" .. key or dollar and "$" .. key or "?"
      start, pos = i + #token, i + #token
    end
  end
  parts[#parts + 1] = sql:sub(start)
  return n, table.concat(parts), order
end

return M
