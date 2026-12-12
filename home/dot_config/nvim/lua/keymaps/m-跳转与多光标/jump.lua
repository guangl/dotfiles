-- 空格 m 分组。用 Flash 标签定位屏幕上可见的文字，常规斜杠搜索仍由编辑器处理。
local function jump() require("flash").jump() end

local maps = {}
for _, mode in ipairs({ "n", "x", "o" }) do
  maps[#maps + 1] = { "s", jump, mode = mode, desc = "跳转到屏幕上的文字" }
end
return maps
