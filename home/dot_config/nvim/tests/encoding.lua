-- 用临时文件覆盖重新读取、编码转换和首次保存，分别检查缓冲区内容及落盘结果。
local api = vim.api

local function check_encoding(dir)
  local path = dir .. "/encoding.txt"
  local gbk = string.char(0xd6, 0xd0, 0xce, 0xc4)
  vim.fn.writefile({ gbk }, path)
  vim.cmd.tabedit(path)
  vim.bo.undofile = false
  local buf = api.nvim_get_current_buf()
  local encoding = require("files.encoding")
  local notify, select = vim.notify, vim.ui.select
  local message
  vim.notify = function(msg) message = msg end
  local function convert(enc)
    vim.ui.select = function(_, _, callback) callback(enc) end
    encoding.convert()
    vim.ui.select = select
  end

  encoding.reopen("utf-8")()
  convert("utf-8")
  assert(not vim.b.encoding_save and message:find("第 1 行第 1 字节"))
  local ok, err = pcall(vim.cmd.write)
  assert(not ok and tostring(err):find("已取消保存") and vim.fn.readfile(path)[1] == gbk)

  encoding.reopen("gbk")()
  assert(api.nvim_get_current_line() == "中文")
  convert("utf-8")
  assert(vim.b.encoding_save == "utf-8")
  vim.cmd("silent write")
  assert(vim.fn.readfile(path)[1] == "中文" and not vim.b.encoding_save)

  -- 转换后再输入 GBK 无法表示的字符，写入前仍要拦截。
  convert("gbk")
  api.nvim_set_current_line("中文😀")
  ok, err = pcall(vim.cmd.write)
  assert(not ok and tostring(err):find("无法无损转换") and vim.fn.readfile(path)[1] == "中文")
  convert("utf-8")
  vim.cmd("silent write")
  assert(vim.fn.readfile(path)[1] == "中文😀")

  local lines = {}
  for i = 1, 1024 do lines[i] = "ok" end
  lines[1025] = "x" .. string.char(0xed, 0xa0, 0x80) -- UTF-16 代理码点
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  convert("gb18030")
  assert(not vim.b.encoding_save and message:find("第 1025 行第 2 字节"))
  vim.notify = notify
  vim.cmd("tabclose!")
  api.nvim_buf_delete(buf, { force = true })
end

local function check_first_save()
  local source = api.nvim_get_current_buf()
  local database = require("database.actions")
  vim.cmd("noautocmd setlocal filetype=mysql")
  -- 模拟两次保存，避免写磁盘。第一次只转换编码，第二次恢复格式化。
  api.nvim_buf_set_lines(0, 0, -1, false, { "select 1" })
  local select, format, calls = vim.ui.select, database.format_lines, 0
  vim.ui.select = function(_, _, callback) callback("gbk") end
  require("files.encoding").convert()
  vim.ui.select = select
  assert(vim.b.encoding_save == vim.bo.fileencoding and vim.bo.fileencoding ~= "")
  database.format_lines = function()
    calls = calls + 1
    return { "select", "  1" }
  end
  for i = 1, 2 do
    for _, event in ipairs({ "BufWritePre", "BufWritePost" }) do
      api.nvim_exec_autocmds(event, { buffer = source, group = "FormatOnSave" })
    end
    assert(calls == i - 1 and vim.b.encoding_save == nil)
  end
  database.format_lines = format
end

return function(dir)
  check_encoding(dir)
  vim.cmd.tabnew()
  vim.bo.undofile = false
  check_first_save()
  vim.cmd("bwipeout!")
end
