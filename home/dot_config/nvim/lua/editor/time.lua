-- 在时间戳与本地日期之间转换。区分秒和毫秒，输入框可使用光标附近的时间戳作为初值。
local M = {}
local function warn(msg) vim.notify(msg, vim.log.levels.WARN) end

local fmt = "%Y-%m-%d %H:%M:%S"
local function default_unit(length)
  if length <= 10 then return "s" end
  if length <= 13 then return "ms" end
end

local function to_date(sign, digits, unit)
  if unit == "" then unit = default_unit(#digits) end
  if unit ~= "s" and unit ~= "ms" then return end
  if #digits > (unit == "ms" and 15 or 12) then return end
  local n = tonumber(sign .. digits)
  local date = os.date(fmt, unit == "ms" and math.floor(n / 1000) or n)
  if not date or #date ~= 19 then return end
  return date .. (unit == "ms" and (".%03d"):format(n % 1000) or "")
end

local function to_timestamp(s)
  local date, frac = s:match("^(.-)%.(%d%d%d)$")
  date = date or s
  local y, m, d, h, min, sec = date:match("^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)$")
  if not y then return end
  local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d),
    hour = tonumber(h), min = tonumber(min), sec = tonumber(sec) })
  if not t or os.date(fmt, t) ~= date then return end
  -- 仅在位数无法表达原单位时加后缀，常用时间戳仍可直接复制为数字。
  local value = frac and t * 1000 + tonumber(frac) or t
  local actual = frac and "ms" or "s"
  local number = ("%.0f"):format(value)
  local length = #number - (value < 0 and 1 or 0)
  return number .. (default_unit(length) == actual and "" or actual)
end

function M.convert(input)
  local s = vim.trim(input)
  local sign, digits, unit = s:match("^(%-?)(%d+)(%a*)$")
  if digits then return to_date(sign, digits, unit) end
  return to_timestamp(s)
end

local function timestamp_at_cursor()
  -- 光标列和 Lua 字符串位置均按字节计。保留负号和单位，排除周围的标点。
  local line, col = vim.api.nvim_get_current_line(), vim.fn.col(".")
  for first, token, after in line:gmatch("()(%-?%d+[%w_]*)()") do
    if first > col then break end
    if col < after then
      if first > 1 and line:sub(first - 1, first - 1):match("[%w_]") then break end
      if M.convert(token) then return token end
      break
    end
  end
  return ""
end

function M.prompt()
  vim.ui.input(
    { prompt = "时间戳（可加 s 或 ms）或本地日期时间：", default = timestamp_at_cursor() },
    function(input)
      if not input then return end
      local result = M.convert(input)
      if not result then return warn("请输入时间戳（如 1000ms）或 YYYY-MM-DD HH:MM:SS[.mmm]") end
      vim.ui.select({ "复制结果", "关闭" }, { prompt = input .. " → " .. result }, function(_, i)
        if i == 1 then vim.fn.setreg("+", result) end
      end)
    end
  )
end
return M
