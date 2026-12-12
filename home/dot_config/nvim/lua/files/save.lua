-- 保存前后分别处理编码和格式化状态。写入前的检查失败时应保留原缓冲区内容。
local M = {}
local api = vim.api
local encoding = require("files.encoding")
local format = require("editor.format")

local titles = {
  [vim.log.levels.ERROR] = "✖ 格式化失败（文件已保存）",
  [vim.log.levels.WARN] = "⚠ 已保存，跳过格式化",
}

local function before_write(event)
  local buf = event.buf
  -- 写入失败不会触发 BufWritePost，重试前先丢弃上次的提示。
  vim.b[buf].save_format_result = nil
  if vim.bo[buf].buftype ~= "" then return end
  -- 编码校验异常必须阻止写入，不能被格式化的错误处理吞掉。
  if encoding.before_write(buf) then return end
  vim.b[buf].save_format_result = format.run(buf, false)
end

local function after_write(event)
  local buf = event.buf
  encoding.after_write(buf)
  local result = vim.b[buf].save_format_result
  if not result then return end
  vim.b[buf].save_format_result = nil
  format.notify(buf, titles[result.level] or "✓ 保存成功", result)
end

function M.setup()
  local group = api.nvim_create_augroup("FormatOnSave", { clear = true })
  api.nvim_create_autocmd("BufWritePre", { group = group, callback = before_write })
  api.nvim_create_autocmd("BufWritePost", { group = group, callback = after_write })
end

return M
