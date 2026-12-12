-- 用独立缓冲区显示命令结果。调用方通过 readonly 指定是否允许编辑输出。
local M = {}

-- 一次性输出使用独立分屏，不占用源文件，也不创建交换文件。
function M.open(text, opts)
  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  local bo = vim.bo[buf]
  bo.buftype, bo.bufhidden, bo.swapfile = "nofile", "wipe", false
  bo.undofile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(text, "\n", { plain = true }))
  if opts and opts.readonly then bo.modifiable = false end
  return buf
end

return M
