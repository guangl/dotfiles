-- 空格 m 分组。区分按匹配文本添加光标和按相邻行添加光标。全部匹配会一次扩大编辑范围。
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
