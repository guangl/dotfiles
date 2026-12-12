-- 空格 e 分组。仅在 Markdown 缓冲区切换渲染，便于在原始标记和阅读效果之间切换。
return {
  {
    "m",
    function()
      if vim.bo.filetype ~= "markdown" then
        return vim.notify("请在 Markdown 文件中使用")
      end
      vim.cmd("RenderMarkdown buf_toggle")
    end,
    desc = "切换当前 Markdown 文件渲染",
  },
}
