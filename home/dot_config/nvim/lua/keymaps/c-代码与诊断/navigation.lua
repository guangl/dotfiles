-- 空格 c 分组。根据语言服务能力选择定义、引用或符号列表，缺少对应能力时给出提示。
local function lsp(method, source, title, opts)
  return function()
    if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/" .. method }) == 0 then
      vim.notify("当前文件没有支持此操作的语言服务器", vim.log.levels.INFO)
      return
    end
    Snacks.picker[source](vim.tbl_extend("force", { title = title }, opts or {}))
  end
end

local function diagnostics()
  local file = vim.api.nvim_buf_get_name(0)
  local dir = vim.bo.buftype == "" and file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  local root = vim.fs.root(dir, ".git") or require("project.command").root(dir)
  if vim.fs.relpath(vim.fn.stdpath("config"), dir) then root = vim.fn.stdpath("config") end
  Snacks.picker.diagnostics({ title = "项目诊断", cwd = root, filter = { cwd = true } })
end

return {
  { "g", lsp("definition", "lsp_definitions", "符号定义"), desc = "跳到定义" },
  { "u", lsp("references", "lsp_references", "符号引用"), desc = "查看引用" },
  {
    "o",
    lsp("documentSymbol", "lsp_symbols", "当前文件大纲", { filter = { default = true, lua = true } }),
    desc = "查看当前文件大纲",
  },
  { "p", diagnostics, desc = "列出项目诊断" },
  { "t", function() require("treesitter-context").toggle() end, desc = "切换顶部代码上下文" },
}
