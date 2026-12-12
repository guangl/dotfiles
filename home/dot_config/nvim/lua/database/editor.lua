-- 按文件类型安装缓冲区局部按键，离开 SQL 类型时恢复原映射。文本包裹操作只修改选区。
local M = {}
local database = require("database.actions")

local function wrap_selection(opener)
  require("editor.selection").replace(function(lines)
    if table.concat(lines, "\n"):find("*/", 1, true) then
      vim.notify("选区已有 */，请选中注释内部的文字", vim.log.levels.WARN)
      return
    end
    lines[1] = opener .. " " .. lines[1]
    lines[#lines] = lines[#lines] .. " */"
    return lines
  end)
end

local function update_maps()
  -- 只撤销仍由本模块持有的按键，保留其他插件后来设置的映射。
  for _, item in ipairs(vim.b.sql_bindings or {}) do
    local current = vim.fn.maparg(item.lhs, item.mode, false, true)
    if current.buffer == 1 and current.callback == item.callback then
      vim.keymap.del(item.mode, item.lhs, { buffer = 0 })
      if item.previous then vim.fn.mapset(item.mode, false, item.previous) end
    end
  end
  vim.b.sql_bindings = nil
  if not database.supports(0) then return end

  local bindings = {}
  local function bind(mode, lhs, callback, desc)
    local previous = vim.fn.maparg(lhs, mode, false, true)
    bindings[#bindings + 1] = {
      mode = mode, lhs = lhs, callback = callback,
      previous = previous.buffer == 1 and previous or nil,
    }
    vim.keymap.set(mode, lhs, callback, { buffer = 0, silent = true, desc = desc })
  end
  if vim.bo.filetype == "sql" or vim.bo.filetype == "plsql" then
    bind("i", "<C-s>", function()
      local completion = require("database.completion")
      if completion:enabled() then completion.signature() else vim.lsp.buf.signature_help() end
    end, "函数签名")
  end
  bind("x", "g/", function() wrap_selection("/*") end, "包裹 SQL 块注释")
  bind("x", "g+", function() wrap_selection("/*+") end, "包裹 SQL Hint")
  if vim.bo.buftype == "" then
    for key, direction in pairs({ h = "左", j = "下", k = "上", l = "右" }) do
      bind("n", "<C-" .. key .. ">", function() vim.cmd.wincmd(key) end, "跳到" .. direction .. "侧窗口")
    end
  end
  vim.b.sql_bindings = bindings
end

function M.refresh_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and (vim.b[buf].sql_bindings or database.supports(buf)) then
      vim.api.nvim_buf_call(buf, update_maps)
    end
  end
end

function M.setup()
  require("database.completion").setup()
  require("database.dm_completion").setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("SQLFileTabs", { clear = true }),
    callback = function(event)
      if vim.b[event.buf].sql_bindings or database.supports(event.buf) then
        vim.api.nvim_buf_call(event.buf, update_maps)
      end
    end,
  })
end

return M
