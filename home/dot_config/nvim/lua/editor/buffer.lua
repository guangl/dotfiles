local M = {}
local api = vim.api

-- 外部命令和同步 LSP 请求等候期间，事件循环仍可能处理编辑或关闭文件。
function M.snapshot(buf)
  local tick = api.nvim_buf_get_changedtick(buf)
  local ft = vim.bo[buf].filetype
  return function()
    return api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == ft and api.nvim_buf_get_changedtick(buf) == tick
  end
end

return M
