-- 空格 e b 分组。菜单负责进入操作，随后输入的字符指定包围符号。替换时先给出旧符号再给出新符号。
return {
  { "a", "sa", remap = true, desc = "添加包围（动作 + 符号）" },
  { "a", "sa", remap = true, mode = "x", desc = "给选区添加包围" },
  { "d", "sd", remap = true, desc = "删除包围（符号）" },
  { "r", "sr", remap = true, desc = "替换包围（旧符号 + 新符号）" },
}
