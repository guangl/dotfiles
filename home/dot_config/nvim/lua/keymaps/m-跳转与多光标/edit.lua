local actions = {
  { "n", "MultipleCursorsAddJumpNextMatch", "添加光标并跳到下一处匹配" },
  { "a", "MultipleCursorsAddMatches", "在当前文件的全部匹配处添加光标" },
  { "j", "MultipleCursorsAddDown", "向下一行添加光标" },
  { "k", "MultipleCursorsAddUp", "向上一行添加光标" },
}

local maps = {}
for _, action in ipairs(actions) do
  for _, mode in ipairs({ "n", "x" }) do
    maps[#maps + 1] = {
      action[1],
      "<cmd>" .. action[2] .. "<cr>",
      mode = mode,
      desc = action[3],
    }
  end
end

return maps
