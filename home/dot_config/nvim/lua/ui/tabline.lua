-- 根据标签页内容生成标题。宽度不足时缩短标签，跳转快捷键与显示顺序共用标签编号。
local M = {}
local api = vim.api

local function colors()
  local function hl(name) return api.nvim_get_hl(0, { name = name, link = false }) end
  local base, panel = hl("Normal"), hl("NormalFloat")
  local blue, muted = hl("Function").fg, hl("Comment").fg
  api.nvim_set_hl(0, "EditorTabNumber", { fg = muted, bg = panel.bg })
  api.nvim_set_hl(0, "EditorTabName", { fg = base.fg, bg = panel.bg })
  api.nvim_set_hl(0, "EditorTabSelected", { fg = base.bg, bg = blue, bold = true })
  api.nvim_set_hl(0, "EditorTabAccent", { fg = blue, bg = base.bg, bold = true })
  api.nvim_set_hl(0, "EditorTabGap", { bg = base.bg })
end

local function label(tab)
  local win = api.nvim_tabpage_get_win(tab)
  if api.nvim_win_get_config(win).relative ~= "" then
    for _, other in ipairs(api.nvim_tabpage_list_wins(tab)) do
      if api.nvim_win_get_config(other).relative == "" then win = other; break end
    end
  end
  local buf = api.nvim_win_get_buf(win)
  local editor = vim.t[tab].duckdb_editor
  if editor and api.nvim_buf_is_valid(editor) then
    return vim.fn.strtrans(vim.b[editor].sql_tab_name), vim.bo[editor].modified
  end
  local ft = vim.bo[buf].filetype
  local name = vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ":t")
  if ft == "snacks_dashboard" then name = "主页"
  elseif vim.bo[buf].buftype == "terminal" then name = "终端"
  elseif name == "" then name = vim.b[buf].sql_tab_name or "未命名" end
  return vim.fn.strtrans(name), vim.bo[buf].modified
end

-- 按屏幕宽度截短文件名；长标签栏优先显示当前页附近的标签。
-- 长标题按可见宽度收缩，给其余标签保留位置。
local function shorten(s, width)
  if vim.fn.strdisplaywidth(s) <= width then return s end
  local result = ""
  for _, ch in ipairs(vim.fn.split(s, "\\zs")) do
    if vim.fn.strdisplaywidth(result .. ch) + 1 > width then break end
    result = result .. ch
  end
  return result .. "…"
end

function M.render()
  local tabs = api.nvim_list_tabpages()
  local current = vim.fn.tabpagenr()
  local count = math.min(#tabs, math.max(1, math.floor((vim.o.columns - 4) / 15)))
  local first = math.max(1, math.min(current - math.floor(count / 2), #tabs - count + 1))
  local last = first + count - 1
  local out = { "%#EditorTabGap#", first > 1 and "‹ " or " " }
  for i = first, last do
    local active = i == current
    local name, modified = label(tabs[i])
    local marker = modified and " ●" or ""
    local width = math.max(2, math.min(25, math.floor((vim.o.columns - 4) / count) - #tostring(i) - 5 - vim.fn.strdisplaywidth(marker)))
    out[#out + 1] = ("%%%dT%%#%s# %d %%#%s# %s%s %%T%%#EditorTabGap# "):format(
      i, active and "EditorTabSelected" or "EditorTabNumber", i,
      active and "EditorTabAccent" or "EditorTabName",
      shorten(name, width):gsub("%%", "%%%%"), marker)
  end
  if last < #tabs then out[#out + 1] = "›" end
  return table.concat(out)
end

function M.jump(number)
  local tab = api.nvim_list_tabpages()[number]
  if tab then api.nvim_set_current_tabpage(tab) end
end

function M.setup_shortcuts()
  for number = 1, 9 do
    vim.keymap.set({ "n", "i", "x", "t" }, ("<D-%d>"):format(number), function()
      M.jump(number)
    end, { desc = ("跳到标签页 %d"):format(number), silent = true })
  end

  -- Kitty 的条件映射只在当前终端运行 Neovim 时生效。MQ== 是 1 的 Base64。
  if not vim.env.KITTY_WINDOW_ID or not api.nvim_ui_send then return end
  local group = api.nvim_create_augroup("KittyTabDigits", { clear = true })
  local function signal(active)
    api.nvim_ui_send("\027]1337;SetUserVar=nvim_tab_digits" .. (active and "=MQ==" or "") .. "\007")
  end
  api.nvim_create_autocmd({ "VimEnter", "VimResume" }, {
    group = group, callback = function() signal(true) end,
  })
  api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, {
    group = group, callback = function() signal(false) end,
  })
  if vim.v.vim_did_enter == 1 then signal(true) end
end

function M.setup()
  M.setup_shortcuts()
  colors()
  api.nvim_create_autocmd("ColorScheme", {
    group = api.nvim_create_augroup("EditorTabColors", { clear = true }),
    callback = colors,
  })
  vim.o.tabline = "%!v:lua.require'ui.tabline'.render()"
end

return M
