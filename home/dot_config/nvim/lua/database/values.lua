-- 把逐行输入转换为 SQL 值列表。引号转义与列表分隔集中处理，选区操作只负责取值和写回。
local M = {}

function M.format(lines, op)
  local values = {}
  for _, line in ipairs(lines) do
    local value = vim.trim(line)
    if value ~= "" then
      if op ~= "comma" then value = "'" .. value:gsub("'", "''") .. "'" end
      table.insert(values, value)
    end
  end
  if #values == 0 then return end
  if op == "in" then return { "IN (" .. table.concat(values, ", ") .. ")" } end
  if op == "comma" then
    for i = 1, #values - 1 do
      values[i] = values[i] .. ","
    end
  end
  return values
end

function M.action(op)
  return function()
    require("editor.selection").replace(function(lines)
      local result = M.format(lines, op)
      if not result then vim.notify("选区没有非空值", vim.log.levels.WARN) end
      return result
    end)
  end
end

return M
