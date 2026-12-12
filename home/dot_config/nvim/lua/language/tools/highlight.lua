-- 先确认运行路径中存在对应语言的高亮查询，避免只有解析器时误判高亮可用。
return function(lang)
  if not vim.api.nvim_get_runtime_file("queries/" .. lang .. "/highlights.scm", false)[1] then
    return false
  end
  local ok, query = pcall(vim.treesitter.query.get, lang, "highlights")
  return ok and query ~= nil
end
