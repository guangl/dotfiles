-- 把声明转换为实际按键。remap 决定目标按键能否继续触发插件映射，更新时按映射 ID 区分保留和删除的条目。
local function set(map)
  vim.keymap.set(map.mode, map.lhs, map.rhs, { desc = map.desc, silent = true, remap = map.remap })
end

local function remove(map) vim.keymap.del(map.mode, map.lhs) end

-- 仅在应用成功后交回新索引。失败时按相反顺序还原已完成的改动。
return function(active, maps)
  local next_active, changed = {}, {}
  local ok, err = pcall(function()
    for _, map in pairs(maps) do
      set(map)
      next_active[map.id] = map
      changed[#changed + 1] = map.id
    end
    for id, map in pairs(active) do
      if not next_active[id] then
        remove(map)
        changed[#changed + 1] = id
      end
    end
  end)
  if not ok then
    for i = #changed, 1, -1 do
      local id = changed[i]
      if active[id] then set(active[id]) else remove(next_active[id]) end
    end
    error(err, 0)
  end
  return next_active
end
