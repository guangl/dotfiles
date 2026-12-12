-- 空格 w 分组。方向键位用于切换邻接窗口，尺寸调整分别以列宽和行高为单位。
local actions = {
  h = { "wincmd h", "切到左侧窗口" },
  j = { "wincmd j", "切到下方窗口" },
  k = { "wincmd k", "切到上方窗口" },
  l = { "wincmd l", "切到右侧窗口" },
  H = { "vertical resize -5", "宽度减少 5 列" },
  L = { "vertical resize +5", "宽度增加 5 列" },
  J = { "resize -2", "高度减少 2 行" },
  K = { "resize +2", "高度增加 2 行" },
  ["="] = { "wincmd =", "均分窗口大小" },
}

local function move_or_resize()
  local key
  local hint = "窗口 · hjkl 切换 · H/L 减宽/加宽 · J/K 降低/增高 · = 均分 · Esc 退出"
  while true do
    local action = actions[key]
    if action then vim.cmd(action[1]) end
    vim.api.nvim_echo({ { hint } }, false, {})
    vim.cmd.redraw()
    local ok, next_key = pcall(vim.fn.getcharstr)
    if not ok or next_key == vim.keycode("<Esc>") or next_key == vim.keycode("<C-c>") then break end
    key = next_key
  end
  vim.api.nvim_echo({ { "" } }, false, {})
end

return {
  { "m", move_or_resize, desc = "连续切换或调整窗口" },
}
