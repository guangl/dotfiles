-- 日志高亮和阅读模式可以分别切换。阅读模式暂时限制修改及高亮列数，退出后恢复原选项。
local M = {}

function M.highlight()
  if vim.bo.syntax == "local_log" then
    vim.bo.syntax = vim.b.previous_log_syntax or ""
  else
    vim.b.previous_log_syntax = vim.bo.syntax
    vim.bo.syntax = "local_log"
  end
end

-- 只在首次进入时保存原选项，重复读取日志不会把临时的只读状态当成初始值。
local function enable_reading()
  if not vim.b.log_options then
    vim.b.log_options = { ro = vim.bo.readonly, ma = vim.bo.modifiable, limit = vim.bo.synmaxcol }
    vim.notify("日志只读，空格 f l r 退出阅读模式")
  end
  vim.bo.readonly, vim.bo.modifiable, vim.bo.synmaxcol = true, false, 512
end

function M.read()
  if vim.b.log_options then
    local old = vim.b.log_options
    vim.bo.readonly, vim.bo.modifiable, vim.bo.synmaxcol = old.ro, old.ma, old.limit
    vim.b.log_options = nil
    vim.notify("已退出日志阅读模式")
  else
    enable_reading()
  end
end

local function on_read(event)
  local buf = event.buf
  -- 重读时 Snacks 可能稍后重设 syntax，等该轮回调完成再应用日志设置。
  vim.schedule(vim.schedule_wrap(function()
    if not vim.api.nvim_buf_is_loaded(buf) then return end
    vim.api.nvim_buf_call(buf, function()
      if vim.bo.syntax ~= "local_log" then M.highlight() end
      if vim.b.log_options or vim.bo.ft == "bigfile" then enable_reading() end
    end)
  end))
end

function M.setup()
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = vim.api.nvim_create_augroup("LocalLog", { clear = true }),
    pattern = { "*.log", "*.log.[0-9]*", "*.LOG", "*.trc" },
    callback = on_read,
  })
end

return M
