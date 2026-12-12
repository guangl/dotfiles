local M = {}

function M.setup()
  -- 行号
  vim.opt.number = true
  vim.opt.relativenumber = true

  -- 缩进
  vim.opt.expandtab = true
  vim.opt.shiftwidth = 2
  vim.opt.tabstop = 2
  vim.opt.autoindent = true

  -- 光标
  vim.opt.scrolloff = 999 -- 让光标尽量保持在窗口中央
  vim.opt.scrolloffpad = 1 -- 允许文件末尾下方留白，最后一行也能居中

  -- 普通复制、删除和粘贴使用系统剪贴板。
  vim.opt.clipboard:append("unnamedplus")

  -- 鼠标
  vim.opt.mouse = ""

  -- :grep 使用 ripgrep，结果可用 :copen 查看。
  vim.opt.grepprg = "rg --vimgrep --smart-case --hidden --glob '!.git' --"
  vim.opt.grepformat = "%f:%l:%c:%m"

  -- 重新打开文件后仍可撤销。
  vim.opt.undofile = true

  vim.opt.shortmess:append("W")

  -- 即使只有一个标签页，也显示顶部标签栏。
  vim.opt.showtabline = 2

  -- GB18030 覆盖常用 GBK 双字节字符，避免重复扫描大日志。
  vim.opt.fileencodings = { "ucs-bom", "utf-8", "gb18030", "latin1" }
end

return M
