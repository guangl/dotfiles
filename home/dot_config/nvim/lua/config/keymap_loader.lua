-- 从 keymaps 子目录提取按键前缀和中文组名。先检查组合键冲突，再把完整清单交给注册模块。
-- 文件路径按相对目录排序，目录决定前缀，文件名只用于组织和定位错误。
local function files(dir)
  local paths = {}
  for path, kind in vim.fs.dir(dir, { depth = math.huge }) do
    if path:match("%.lua$") and (kind == "file"
      or (kind == "link" and vim.fn.filereadable(vim.fs.joinpath(dir, path)) == 1)) then
      paths[#paths + 1] = path
    end
  end
  table.sort(paths)
  return paths
end

local function folders(path)
  local prefix, parents = "<leader>", {}
  for folder in path:gmatch("([^/]+)/") do
    local key, label = folder:match("^([%w])%-(.+)$")
    prefix = prefix .. (key or vim.fn.strcharpart(folder, 0, 1))
    parents[#parents + 1] = { lhs = prefix, label = label or folder }
  end
  return prefix, parents
end

-- 文本索引用于查阅原始定义，编码后的 id 同时用于冲突检查和热加载。
local function register(menu, map, file, parent)
  local name = map.mode .. ":" .. map.lhs
  if parent and menu.groups[name] == map.desc then return end
  if menu.maps[name] then error("快捷键重复或菜单冲突：" .. map.lhs .. " (" .. file .. ")") end

  map.id = map.mode .. ":" .. vim.keycode(map.lhs)
  local previous = menu.keys[map.id]
  if previous then error("快捷键重复：" .. previous.lhs .. " 与 " .. map.lhs .. " (" .. file .. ")") end
  if parent then menu.groups[name] = map.desc end
  menu.maps[name], menu.keys[map.id] = map, map
end

local function load_file(menu, dir, path)
  local file = vim.fs.joinpath(dir, path)
  local entries = dofile(file)
  assert(type(entries) == "table" and vim.islist(entries), "快捷键文件应返回列表：" .. file)
  local prefix, parents = folders(path)
  for _, entry in ipairs(entries) do
    assert(type(entry) == "table", "快捷键条目应为表：" .. file)
    local key, mode = entry[1], entry.mode or "n"
    assert(type(key) == "string" and key ~= "", "缺少按键：" .. file)
    assert(type(mode) == "string" and mode:match("^[nxvsocitl]$"), "快捷键模式无效：" .. file)
    assert(entry.remap == nil or type(entry.remap) == "boolean", "remap 应为布尔值：" .. file)
    -- 显式写出的 <leader> 从根菜单开始，其他按键接在当前目录前缀后面。
    local lhs = vim.startswith(key, "<leader>") and key or (prefix .. key)
    local desc = entry.group or entry.desc
    assert(desc == nil or type(desc) == "string", "菜单说明应为字符串：" .. file)
    local rhs = entry.group and "<Nop>" or entry[2]
    assert(type(rhs) == "string" or type(rhs) == "function", "缺少操作：" .. lhs .. " (" .. file .. ")")
    -- v 同时占用可视和选择模式，拆开后才能与 x、s 检查冲突及正确撤销。
    for _, m in ipairs(mode == "v" and { "x", "s" } or { mode }) do
      for _, parent in ipairs(parents) do
        register(menu, { mode = m, lhs = parent.lhs, rhs = "<Nop>", desc = parent.label }, file, true)
      end
      register(menu, { mode = m, lhs = lhs, rhs = rhs, remap = entry.remap, desc = desc }, file)
    end
  end
end

-- 全部文件解析后再检查前缀，避免结果依赖文件名或动作顺序。
-- 检查完整按键是否占用了另一组按键所需的中间前缀。
local function validate_prefixes(keys)
  for id, map in pairs(keys) do
    for i = #map.mode + 2, #id - 1 do
      local parent = keys[id:sub(1, i)]
      if parent and parent.rhs ~= "<Nop>" then
        error("快捷键前缀冲突：" .. parent.lhs .. " 与 " .. map.lhs)
      end
    end
  end
end

return function(dir)
  assert(vim.fn.isdirectory(dir) == 1, "找不到快捷键目录：" .. dir)
  local menu = { maps = {}, keys = {}, groups = {} }
  for _, path in ipairs(files(dir)) do load_file(menu, dir, path) end
  validate_prefixes(menu.keys)
  return menu.maps
end
