-- 空格 t 分组。标签页导航和关闭操作以整页为单位。编号跳转由顶部标签栏提供。
local maps = {
  { "n", "<cmd>tabnew<cr>", desc = "新建空白标签页" },
  { "h", "<cmd>tabprevious<cr>", desc = "上一个标签页" },
  { "l", "<cmd>tabnext<cr>", desc = "下一个标签页" },
  { "o", "<cmd>tabonly<cr>", desc = "关闭其他标签页" },
  { "s", "<cmd>tab split<cr>", desc = "在新标签页查看当前文件" },
  { "x", "<cmd>tabclose<cr>", desc = "关闭当前标签页" },
}

for number = 1, 9 do
  maps[#maps + 1] = {
    tostring(number),
    function() require("ui.tabline").jump(number) end,
    desc = ("跳到标签页 %d"):format(number),
  }
end
return maps
