-- 空格 e 分组。普通模式下接动作确定范围，可视模式下直接采用选区，两者均先进入对齐预览。
return {
  { "a", "gA", remap = true, mode = "x", desc = "预览选区对齐" },
  { "a", "gA", remap = true, desc = "预览对齐（接动作）" },
}
