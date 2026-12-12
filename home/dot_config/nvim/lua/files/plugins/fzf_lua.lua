-- 保留禁用声明，避免与当前的 Snacks 文件选择器同时注册相似的搜索入口。
return {
  "ibhagwan/fzf-lua",
  enabled = false, -- 快捷键、文件和正文搜索统一使用 Snacks Picker。
}
