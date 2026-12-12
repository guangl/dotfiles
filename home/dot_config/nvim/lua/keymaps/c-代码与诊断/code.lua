-- 空格 c 分组。格式化走统一编辑入口，重命名与代码操作依赖当前缓冲区已连接的语言服务。
return {
  {
    "i",
    function()
      if vim.api.nvim_get_current_line():match("^%s*$") then
        vim.api.nvim_feedkeys(vim.keycode('"_cc'), "n", false)
      else
        vim.cmd.startinsert()
      end
    end,
    desc = "按当前缩进插入",
  },
  { "f", "<cmd>Format<cr>", desc = "格式化当前文件" },
  { "r", vim.lsp.buf.rename, desc = "重命名符号" },
  { "a", vim.lsp.buf.code_action, desc = "查看可用代码操作" },
}
