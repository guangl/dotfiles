-- 由添加光标的命令触发加载。单次跳到下一个匹配与一次选中全部匹配使用不同命令。
return {
  "brenton-leighton/multiple-cursors.nvim",
  version = "*",

  cmd = {
    "MultipleCursorsAddJumpNextMatch",
    "MultipleCursorsAddMatches",
    "MultipleCursorsAddDown",
    "MultipleCursorsAddUp",
  },

  opts = {
    -- “全部匹配”覆盖当前文件，包括屏幕外的行。
    match_visible_only = false,
  },
}
