-- 根据可用空间安排启动页内容，调整布局时以当前窗口尺寸为准。
-- https://github.com/AstroNvim/AstroNvim/blob/main/lua/astronvim/plugins/snacks.lua
local header = table.concat({
  "███   ██ ███████  ██████  ██    ██ ██ ███    ███",
  "████  ██ ██      ██    ██ ██    ██ ██ ████  ████",
  "██ ██ ██ █████   ██    ██ ██    ██ ██ ██ ████ ██",
  "██  ████ ██      ██    ██  ██  ██  ██ ██  ██  ██",
  "██   ███ ███████  ██████    ████   ██ ██      ██",
}, "\n")

local function layout(dashboard)
  local size = dashboard:size()
  dashboard.opts.width = math.min(46, math.max(20, size.width - 4))
  local compact = size.height < 16 or size.width < 50
  local spacious = size.height >= 30
  return {
    { header = compact and "Neovim" or header, padding = spacious and 5 or 1 },
    { section = "keys", gap = size.height >= 24 and 1 or 0, padding = spacious and 3 or 1 },
    { section = "startup", enabled = size.width >= 42 },
  }
end

return {
  enabled = true,
  preset = {
    keys = vim.tbl_map(function(entry)
      return { key = entry.key, icon = entry.icon, desc = entry.desc, action = ":" .. entry.name }
    end, require("files.navigation")),
  },
  sections = { layout },
}
