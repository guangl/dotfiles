-- 空格 g 分组。以 Git 改动块为单位导航、预览和更新暂存区。操作前检查当前文件是否已挂载 Gitsigns。
local function hunk(action)
  return function()
    if not vim.b.gitsigns_status_dict then
      vim.notify("当前文件尚未启用 Git 改动标记", vim.log.levels.WARN)
      return
    end
    action(require("gitsigns"))
  end
end

return {
  { "n", hunk(function(gs) gs.nav_hunk("next") end), desc = "下一处 Git 改动" },
  { "p", hunk(function(gs) gs.nav_hunk("prev") end), desc = "上一处 Git 改动" },
  { "h", hunk(function(gs) gs.preview_hunk() end), desc = "预览当前改动块" },
  { "a", hunk(function(gs) gs.stage_hunk() end), desc = "暂存或取消暂存当前改动块" },
}
