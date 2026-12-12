local M = {}

-- 异步安装完成后也按相同规则判断，避免接入已关闭、已改类型或大文件缓冲区。
function M.current(buf)
  if not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].buftype ~= "" then return end
  local ft = vim.bo[buf].filetype
  if ft ~= "" and ft ~= "bigfile" then return ft end
end

function M.on_open(group, callback)
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup(group, { clear = true }),
    callback = function(event)
      local ft = M.current(event.buf)
      if ft then callback(event.buf, ft) end
    end,
  })
end

return M
