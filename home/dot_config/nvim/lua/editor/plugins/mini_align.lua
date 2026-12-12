-- 仅保留 gA 预览式对齐入口。空字符串关闭直接对齐映射，方便先检查分隔符再确认。
-- 保留普通模式 ga 查看字符编码，选区和普通模式均用 gA 预览对齐。
return {
  "nvim-mini/mini.align",
  keys = { { "gA", mode = { "n", "x" } } },
  main = "mini.align",
  opts = { mappings = { start = "", start_with_preview = "gA" } },
}
