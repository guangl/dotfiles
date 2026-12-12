-- 空格 g 分组。查看文件或当前行的版本记录，确认条目时展示差异，避免切换工作区版本。
local function history(source, title)
  return function()
    local file = vim.api.nvim_buf_get_name(0)
    if vim.bo.buftype ~= "" or file == "" or not vim.fs.root(file, ".git") then
      vim.notify("请在 Git 仓库中的文件上查看历史", vim.log.levels.WARN)
      return
    end
    -- 这两个选择器的默认确认动作会检出提交。这里只浏览差异。
    Snacks.picker[source]({ title = title, confirm = "close" })
  end
end

return {
  { "f", history("git_log_file", "当前文件的提交历史"), desc = "查看当前文件的提交历史" },
  { "b", history("git_log_line", "当前行的提交历史"), desc = "查看当前行的提交历史" },
}
