-- 全局编辑默认值。文件类型脚本仍可覆盖当前窗口或缓冲区的局部选项。
local M = {}

function M.setup()
  -- 行号
  -- 当前行显示绝对行号，其他行显示相对距离，便于配合数字和移动命令。
  vim.opt.number = true
  vim.opt.relativenumber = true

  -- 缩进
  -- 输入制表键时插入空格。shiftwidth 控制每级缩进，tabstop 控制文件中已有制表符的显示宽度。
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
  -- 留空后不接管鼠标事件，终端仍可按自身设置处理选中文字。
  vim.opt.mouse = ""

  -- :grep 使用 ripgrep，结果可用 :copen 查看。
  vim.opt.grepprg = "rg --vimgrep --smart-case --hidden --glob '!.git' --"
  -- 按文件名、行、列和消息解析 rg 的输出，调整 grepprg 的输出格式时要同步修改。
  vim.opt.grepformat = "%f:%l:%c:%m"

  -- 重新打开文件后仍可撤销。
  vim.opt.undofile = true

  -- W 省略常规写入成功消息，写入失败仍会报错。
  vim.opt.shortmess:append("W")

  -- 即使只有一个标签页，也显示顶部标签栏。
  vim.opt.showtabline = 2

  -- GB18030 覆盖常用 GBK 双字节字符，避免重复扫描大日志。
  vim.opt.fileencodings = { "ucs-bom", "utf-8", "gb18030", "latin1" }
end

return M
