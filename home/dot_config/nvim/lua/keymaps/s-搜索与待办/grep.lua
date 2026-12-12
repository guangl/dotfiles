-- 空格 s 分组。按当前文件、项目正文或光标下的词选择搜索范围。大文件走原生搜索以减少内存占用。
local snacks = require("snacks")

local function lines()
  -- 行选择器会复制整个缓冲区并收集高亮，大文件沿用原生搜索。
  if vim.bo.filetype == "bigfile" then
    vim.api.nvim_feedkeys("/", "n", false)
    return
  end
  snacks.picker.lines({ title = "搜索当前文件" })
end

return {
  { "g", "<cmd>GrepText<cr>", desc = "搜索正文" },
  { "l", lines, desc = "搜索当前文件" },
  { "k", function() require("quicker").toggle({ focus = true }) end, desc = "切换搜索结果列表" },
  { "w", function() snacks.picker.grep_word() end, desc = "搜索光标下的词" },
  { "r", function() snacks.picker.resume() end, desc = "恢复上次搜索" },
}
