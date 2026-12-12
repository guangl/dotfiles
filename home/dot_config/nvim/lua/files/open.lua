-- 统一处理从选择器打开文件时的窗口和标签选择，SQL 文件和 DuckDB 工作区有专门的打开路径。
local M = {}
local api = vim.api

function M.setup()
  api.nvim_create_autocmd("BufReadCmd", {
    group = api.nvim_create_augroup("OpenDuckDB", { clear = true }),
    pattern = "*.[dD][uU][cC][kK][dD][bB]",
    callback = function(event)
      local buf = event.buf
      local path = api.nvim_buf_get_name(buf)
      vim.bo[buf].buftype = "nofile"
      vim.bo[buf].bufhidden = "wipe"
      vim.bo[buf].swapfile = false
      vim.bo[buf].modifiable = false
      api.nvim_create_autocmd("BufWinEnter", {
        buffer = buf, once = true, nested = true,
        callback = function() require("database.workspace").open(path) end,
      })
    end,
  })
end

-- 按缓冲区识别文件，优先复用当前标签页中的普通窗口。
local function visible_window(path)
  -- bufadd 按文件名查找或登记缓冲区，避免 bufnr 把 []、* 等当作模式。
  local buf = vim.fn.bufadd(path)
  local current = api.nvim_get_current_tabpage()
  local fallback
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if api.nvim_win_get_config(win).relative == "" then
      if api.nvim_win_get_tabpage(win) == current then return win end
      fallback = win
    end
  end
  return fallback
end

function M.file(path, pos)
  path = vim.fn.fnamemodify(path, ":p")
  if path:lower():match("%.duckdb$") then return require("database.workspace").open(path, true) end

  local target = visible_window(path)
  local editor = vim.t.duckdb_editor
  if target then
    api.nvim_set_current_win(target)
  elseif editor and api.nvim_buf_is_valid(editor) and path:lower():match("%.sql$") then
    require("database.workspace").open(vim.b[editor].db:sub(8), true, nil, path)
  else
    vim.cmd.tabedit({ args = { path }, magic = { file = false, bar = false } })
  end
  if pos and pos[1] then
    local row = math.min(pos[1], api.nvim_buf_line_count(0))
    api.nvim_win_set_cursor(0, { math.max(1, row), math.max(0, pos[2] or 0) })
    vim.cmd("normal! zvzz")
  end
end

function M.confirm(picker, item, action)
  if action and action.cmd then
    return require("snacks.picker.actions").jump(picker, item, action)
  end
  local items = picker:selected({ fallback = true })
  picker:norm(function()
    picker:close()
    for _, selected in ipairs(items) do
      local path = require("snacks").picker.util.path(selected)
      if path then M.file(path, selected.pos) end
    end
  end)
end

return M
