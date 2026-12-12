local function jump() require("flash").jump() end

local maps = {}
for _, mode in ipairs({ "n", "x", "o" }) do
  maps[#maps + 1] = { "s", jump, mode = mode, desc = "跳转到屏幕上的文字" }
end
return maps
