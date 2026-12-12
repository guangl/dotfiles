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
