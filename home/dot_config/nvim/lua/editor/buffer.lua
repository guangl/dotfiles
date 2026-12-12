-- 用缓冲区身份和修改状态检查异步任务的输入是否仍然有效，调用方在写回前再次检查。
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
