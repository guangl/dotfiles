local text = require("editor.text")
local maps = { { "t", require("editor.time").prompt, desc = "时间戳与本地时间互转" } }
for _, mode in ipairs({ "n", "x" }) do
  table.insert(maps, { "s", text.lines("sort"), mode = mode, desc = "按行排序" })
  table.insert(maps, { "d", text.lines("unique"), mode = mode, desc = "按行去重（保留首次）" })
end
return maps
