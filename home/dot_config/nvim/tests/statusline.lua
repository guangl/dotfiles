-- 以不同窗口宽度渲染状态栏，检查哪些字段应保留、缩短或隐藏。
local api = vim.api
local status = require("ui.statusline")

local function render(columns)
  local result = api.nvim_eval_statusline(status.render(columns), { maxwidth = columns })
  assert(result.width <= columns, result.str)
  return result.str
end

local function expect(line, parts)
  for _, part in ipairs(parts) do assert(line:find(part, 1, true), part .. " 不在状态栏 " .. line) end
end

return function(dir)
  assert(vim.o.laststatus == 3 and not vim.o.showmode)
  assert(vim.o.statusline:find("ui.statusline", 1, true))
  local path = dir .. "/中文%{1+1}.log"
  vim.fn.writefile({ string.rep("a", 2047) }, path)
  vim.cmd("noautocmd tabnew")
  local buf = api.nvim_get_current_buf()
  vim.bo.swapfile = false
  api.nvim_buf_set_name(buf, path)
  local function event(name)
    api.nvim_exec_autocmds(name, { group = "EditorStatus", buf = buf, data = { client_id = 91 } })
  end
  event("BufReadPost")
  api.nvim_buf_set_lines(buf, 0, -1, false, { "abc", "def", "ghi", "jkl" })
  api.nvim_win_set_cursor(0, { 2, 1 })
  vim.cmd("noautocmd setlocal ft=bigfile syntax=local_log fenc=gbk ff=dos readonly")
  vim.b.gitsigns_status_dict = { head = "topic%{2+2}", added = 3, changed = 2, removed = 1 }
  local ns = api.nvim_create_namespace("StatusTest")
  vim.diagnostic.set(ns, buf, { { lnum = 0, col = 0, severity = vim.diagnostic.severity.ERROR, message = "test" } })
  local clients = vim.lsp.get_clients
  vim.lsp.get_clients = function() return { { id = 91, name = "test_ls" } } end
  local ok, err = pcall(function()
    event("LspAttach")
    expect(render(170), {
      "中文%{1+1}.log", "●", "只读", "Git topic%{2+2}", "+3", "~2", "-1", "E1", "LSP test_ls",
      "大日志", "GBK", "CRLF", "2.0 KiB", "2/4:2", "50%",
    })
    event("LspDetach")
  end)
  vim.lsp.get_clients = clients
  assert(ok, err)
  assert(not render(170):find("test_ls", 1, true))
  vim.diagnostic.reset(ns, buf)
  assert(not render(170):find("E1", 1, true))
  expect(render(32), { "只读", ".log", "2/4:2" })
  local actual = api.nvim_eval_statusline(vim.o.statusline, { maxwidth = vim.o.columns }).str
  expect(actual, { "只读", "2/4:2" })

  -- 重绘不重新访问磁盘，保存事件后才更新大小。
  vim.fn.writefile({ "test" }, path)
  expect(render(80), { "2.0 KiB" })
  event("BufWritePost")
  expect(render(80), { "5 B" })
  vim.bo.buftype = "nofile"
  expect(render(80), { "临时输出" })
  assert(not render(80):find("GBK", 1, true))
  vim.cmd("noautocmd bwipeout!")
end
