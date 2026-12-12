-- 按行排序或去重时保留行作为处理单位，去重保留第一次出现的内容。
local M = {}
local selection = require("editor.selection")
local api = vim.api

function M.lines(op)
  return function()
    if not vim.bo.modifiable then return vim.notify("当前缓冲区不可修改", vim.log.levels.WARN) end
    local first, last = selection.line_range()
    if not first then return end
    local lines = api.nvim_buf_get_lines(0, first, last, true)
    local result = vim.list_slice(lines)
    if op == "sort" then
      table.sort(result)
    else
      vim.list.unique(result)
    end
    if not vim.deep_equal(result, lines) then
      api.nvim_buf_set_lines(0, first, last, true, result)
    end
  end
end

return M
