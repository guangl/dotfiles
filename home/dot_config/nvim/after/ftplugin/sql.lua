-- DBUI's immediate <Leader>S mapping shadows the session menu.
for _, mode in ipairs { "n", "v" } do
  local binding = vim.fn.maparg("<Leader>S", mode, false, true)
  if binding.buffer == 1 and binding.rhs == "<Plug>(DBUI_ExecuteQuery)" then
    vim.keymap.del(mode, "<Leader>S", { buffer = true })
  end
end

-- DBUI provides its execution handler in its own query buffers.
if vim.b.dbui_db_key_name then
  vim.keymap.set({ "n", "x" }, "<LocalLeader>S", "<Plug>(DBUI_ExecuteQuery)", {
    buffer = true,
    silent = true,
    desc = "DBUI: 执行查询",
  })
  vim.b.undo_ftplugin = (vim.b.undo_ftplugin or "")
    .. " | silent! nunmap <buffer> <LocalLeader>S| silent! xunmap <buffer> <LocalLeader>S"
end
