-- 保留普通模式 ga 查看字符编码，选区和普通模式均用 gA 预览对齐。
return {
  "nvim-mini/mini.align",
  main = "mini.align",
  opts = { mappings = { start = "", start_with_preview = "gA" } },
}
