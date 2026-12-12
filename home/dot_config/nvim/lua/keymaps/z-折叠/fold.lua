return {
  { "a", "za", desc = "切换当前折叠" },
  { "c", function() require("ufo").closeAllFolds() end, desc = "全部折叠" },
  { "o", function() require("ufo").openAllFolds() end, desc = "全部展开" },
  { "p", function() require("ufo").peekFoldedLinesUnderCursor() end, desc = "预览折叠内容" },
}
