-- 检查搜索框的局部回车映射能否保留，并验证 Lua 表内换行时的括号展开和缩进。
local api = vim.api
local buf = api.nvim_create_buf(false, true)
api.nvim_buf_call(buf, function()
  vim.keymap.set("i", "<CR>", "<Nop>", { buffer = buf })
  api.nvim_exec_autocmds("InsertEnter", { group = "LoadMiniPairs" })
  assert(vim.fn.maparg("<CR>", "i") == "<Nop>", "不能覆盖搜索框的回车")
  vim.keymap.del("i", "<CR>", { buffer = buf })
  assert(vim.fn.maparg("<CR>", "i") == "v:lua.MiniPairs.cr()", "搜索框关闭后缺少回车映射")

  vim.bo.filetype = "lua"
  api.nvim_feedkeys(vim.keycode("i  opts = {<CR>X<Esc>"), "xt", false)
  assert(vim.deep_equal(api.nvim_buf_get_lines(buf, 0, -1, false), {
    "  opts = {", "    X", "  }",
  }), "Lua 表内回车应展开括号并缩进")
end)
api.nvim_buf_delete(buf, { force = true })
