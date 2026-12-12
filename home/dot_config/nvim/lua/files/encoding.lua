-- 区分读入编码和写出编码。重读会重新解释磁盘字节，转换则准备下次写入时使用的编码。
local M = {}

-- ++bad=keep 会把未解码的字节留在缓冲区。只接受有效 Unicode 标量值。
local lpeg = vim.lpeg
local utf8_prefix = (lpeg.utfR(0, 0xd7ff) + lpeg.utfR(0xe000, 0x10ffff)) ^ 0

function M.invalid_utf8_byte(text)
  local pos = utf8_prefix:match(text)
  if pos <= #text then return pos end
end

-- 在调用外部工具前也做同样的检查，发现异常后保留写入保护。
function M.check_utf8(buf, text, source)
  local pos = M.invalid_utf8_byte(text)
  if not pos then return end
  vim.b[buf].encoding_raw = true
  if type(source) == "number" then source = ("第 %d 行"):format(source) end
  return ("%s第 %d 字节不是有效的 UTF-8，请按原文件编码重读或修正内容"):format(source, pos)
end

local function validate(buf, enc)
  for i = 0, vim.api.nvim_buf_line_count(buf) - 1, 1024 do
    local lines = vim.api.nvim_buf_get_lines(buf, i, i + 1024, false)
    for j, line in ipairs(lines) do
      local err = M.check_utf8(buf, line, i + j)
      if err then return err end
    end
    if enc and enc ~= "utf-8" then
      local chunk = table.concat(lines, "\n")
      -- Vimscript 会把含 NUL 的 Lua 字符串转为 Blob，直接用 Lua 接口保留原字节。
      local bytes = vim.iconv(chunk, "utf-8", enc)
      if not bytes or vim.iconv(bytes, enc, "utf-8") ~= chunk then
        return "存在无法无损转换为 " .. enc .. " 的字符"
      end
    end
  end
end

function M.reopen(enc)
  return function()
    if vim.bo.modified then
      return vim.notify("有未保存的修改，已取消重新打开", vim.log.levels.WARN)
    end
    if vim.bo.buftype ~= "" or vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 0 then
      return vim.notify("请先打开本地文件", vim.log.levels.WARN)
    end
    local view = vim.fn.winsaveview()
    vim.cmd("keepalt edit ++enc=" .. enc .. " ++bad=keep")
    vim.b.encoding_save, vim.b.encoding_tick = nil, nil
    vim.b.encoding_raw = true
    vim.fn.winrestview(view)
    vim.notify("读取编码：" .. vim.bo.fileencoding)
  end
end

function M.prepare(buf, enc)
  local bo, state = vim.bo[buf], vim.b[buf]
  if bo.readonly or not bo.modifiable or bo.buftype ~= "" then
    return "请在可编辑的普通文件中转换编码", vim.log.levels.WARN
  end
  local err = validate(buf, enc)
  if err then return "已取消转换：" .. err, vim.log.levels.ERROR end
  if enc ~= "utf-8" then bo.bomb = false end
  bo.fileencoding = enc
  -- gbk 会规范化为 cp936，保存时必须比较 Neovim 的实际值。
  state.encoding_save = bo.fileencoding
  state.encoding_tick = vim.api.nvim_buf_get_changedtick(buf)
  state.encoding_raw = nil
end

function M.convert()
  local buf = vim.api.nvim_get_current_buf()
  vim.ui.select({ "utf-8", "gbk", "gb18030" }, { prompt = "选择保存编码" }, function(enc)
    if not enc or vim.api.nvim_get_current_buf() ~= buf then return end
    local err, level = M.prepare(buf, enc)
    if err then return vim.notify(err, level) end
    vim.notify("已设置为 " .. enc .. "，请用 :w 保存")
  end)
end

-- 仅重读后首次写入、或选好编码后又发生编辑时需要复查。
function M.before_write(buf)
  local b = vim.b[buf]
  local pending = b.encoding_save == vim.bo[buf].fileencoding
  if b.encoding_raw or (pending and b.encoding_tick ~= vim.api.nvim_buf_get_changedtick(buf)) then
    local enc = vim.bo[buf].fileencoding
    local err = validate(buf, enc ~= "" and enc or nil)
    if err then error("已取消保存：" .. err, 0) end
  end
  return pending
end

function M.after_write(buf)
  local b = vim.b[buf]
  b.encoding_save, b.encoding_tick, b.encoding_raw = nil, nil, nil
end

return M
