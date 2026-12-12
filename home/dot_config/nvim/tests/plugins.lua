-- 检查插件配置和 Quickfix 的实际行为，覆盖结果列表的编辑限制。
local api, fn = vim.api, vim.fn

local function check_plugins()
  local names = { "gitsigns.nvim", "nvim-treesitter-context" }
  require("lazy").load({ plugins = names })
  for _, name in ipairs(names) do
    local plugin = require("lazy.core.config").plugins[name]
    assert(plugin and plugin._.installed and plugin._.loaded, name)
  end
  for _, key in ipairs({ "gn", "gp", "gh", "ga", "gf", "gb", "sl", "sk", "flg", "ct", "cg", "cu", "co", "cp", "pt" }) do
    assert(fn.maparg("<leader>" .. key, "n") ~= "", key)
  end
  local context = require("treesitter-context")
  local toggle = fn.maparg("<leader>ct", "n", false, true).callback
  assert(context.enabled())
  toggle()
  assert(not context.enabled())
  toggle()
  assert(context.enabled())
end

local function check_quickfix()
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(buf, 0, -1, false, { "one", "two", "match", "four", "five" })
  fn.setqflist({ { bufnr = buf, lnum = 3, text = "match" } })
  vim.cmd.copen()
  assert(require("lazy.core.config").plugins["quicker.nvim"]._.loaded, "打开 Quickfix 时应加载 quicker")
  assert(vim.bo.buftype == "quickfix" and not vim.bo.modifiable)
  fn.maparg(">", "n", false, true).callback()
  assert(#fn.getqflist() == 5)
  fn.maparg("<", "n", false, true).callback()
  assert(#fn.getqflist() == 1 and fn.getqflist()[1].lnum == 3)
  vim.cmd.cclose()
  fn.setqflist({}, "f")
  api.nvim_buf_delete(buf, { force = true })
end

return function()
  check_plugins()
  check_quickfix()
end
