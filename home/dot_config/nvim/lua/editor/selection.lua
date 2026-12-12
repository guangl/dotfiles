-- 统一处理可视模式的选区边界。读取和替换共用范围计算，避免多字节字符被截断。
local M = {}
local api, fn = vim.api, vim.fn
local snapshot = require("editor.buffer").snapshot

function M.leave() vim.cmd.normal({ args = { vim.keycode("<Esc>") }, bang = true }) end

local function region(allow_block)
  local mode = fn.mode()
  if mode ~= "v" and mode ~= "V" and not (allow_block and mode == vim.keycode("<C-v>")) then
    vim.notify("请用 v 选文字或 V 选整行", vim.log.levels.WARN)
    return
  end
  local opts = { type = mode, exclusive = vim.o.selection == "exclusive" }
  return fn.getpos("v"), fn.getpos("."), opts
end

-- 块选只用于复制或执行，不允许用连续文本覆盖。
function M.read(allow_block)
  local a, b, opts = region(allow_block)
  if not a then return end
  local lines = fn.getregion(a, b, opts)
  if #lines > 0 then return lines, { mode = opts.type, anchor = a, cursor = b, opts = opts } end
end

-- getregionpos 处理反向、多字节和 exclusive 选区，末端列为最后一个字节。
local function bounds(a, b, opts)
  local pos = fn.getregionpos(a, b, opts)
  if #pos > 0 then return pos[1][1], pos[#pos][2] end
end

function M.line_range()
  if fn.mode() == "n" then return 0, api.nvim_buf_line_count(0) end
  local a, b, opts = region()
  if not a then return end
  -- 常规选区只读端点，避免为每一行创建坐标表。
  if opts.type == "V" or not opts.exclusive then
    M.leave()
    return math.min(a[2], b[2]) - 1, math.max(a[2], b[2])
  end
  local first, last = bounds(a, b, opts)
  if not first then return end
  M.leave()
  return first[2] - 1, last[2]
end

-- 变换函数返回 nil 时保留原选区。直接按字节范围写回，不借用寄存器。
function M.replace(transform)
  if not vim.bo.modifiable then return vim.notify("当前缓冲区不可修改", vim.log.levels.WARN) end
  local lines, selected = M.read()
  if not lines then return end
  local a, b, opts = selected.anchor, selected.cursor, selected.opts
  local first, last = bounds(a, b, opts)
  if not first then return end
  local buf = api.nvim_get_current_buf()
  local unchanged = snapshot(buf)
  local result = transform(vim.list_slice(lines))
  if not result then return end
  if not unchanged() or api.nvim_get_current_buf() ~= buf or not vim.bo.modifiable or fn.mode() ~= opts.type
    or not vim.deep_equal(a, fn.getpos("v")) or not vim.deep_equal(b, fn.getpos(".")) then
    return vim.notify("选区已变化，已取消替换", vim.log.levels.WARN)
  end
  M.leave()
  if vim.deep_equal(lines, result) then return end
  if opts.type == "V" then
    api.nvim_buf_set_lines(buf, first[2] - 1, last[2], true, result)
  else
    api.nvim_buf_set_text(buf, first[2] - 1, math.max(0, first[3] - 1), last[2] - 1, last[3], result)
  end
end

return M
