-- 核对菜单声明与已注册的按键，区分按键模式，避免把不同模式下的同名映射误判为冲突。
local read = require("config.keymap_loader")
local apply = require("config.keymap_apply")

local function check_live()
  local root = vim.fn.stdpath("config")
  local maps = require("config.keymap_loader")(root .. "/lua/keymaps")
  for _, map in pairs(maps) do
    local actual = vim.fn.maparg(map.lhs, map.mode, false, true)
    assert(actual.desc == map.desc, map.mode .. " " .. map.lhs)
    -- 动作键不能同时是另一个动作的前缀，否则输入后会等待超时。
    if map.rhs ~= "<Nop>" then
      for _, other in pairs(maps) do
        if other.mode == map.mode and other ~= map then
          assert(not vim.startswith(other.lhs, map.lhs), map.lhs .. " 与 " .. other.lhs .. " 冲突")
        end
      end
    end
  end
  assert(not maps["n:<leader>dr"] and maps["x:<leader>dr"], "执行 SQL 仅限选区")
  assert(maps["n:<leader>fw"].rhs == "<cmd>write<cr>")
  assert(maps["n:<leader>?"] and maps["n:<leader>ff"] and maps["n:<leader>gg"])
  return vim.tbl_count(maps)
end

return function(dir)
  local count = check_live()
  local root = vim.fs.joinpath(dir, "keymaps")
  vim.fn.mkdir(root, "p")
  local function load(entries)
    vim.fn.writefile({ "return " .. entries }, root .. "/keys.lua")
    return read(root)
  end
  for _, entries in ipairs({
    '{{"a","one"},{"ab","two"}}',
    '{{"ab","two"},{"a","one"}}',
    '{{"<Space>","one"},{" x","two"}}',
  }) do
    local ok, err = pcall(load, entries)
    assert(not ok and tostring(err):find("前缀冲突"), tostring(err))
  end
  assert(load('{{"a","one"},{"ab","two",mode="x"}}'))
  assert(load('{{"a",group="菜单"},{"ab","two"}}'))
  assert(not pcall(load, '{{"Q<Space>","one"},{"Q ","two"}}'))
  assert(not pcall(load, '{key="拼写错误"}'))
  assert(not pcall(load, '{{"a","one",mode="v"},{"ab","two",mode="x"}}'))
  assert(not pcall(load, '{{"a","one",mode="v"},{"a","two",mode="s"}}'))
  assert(not pcall(load, '{{"a","one",remap=1}}'))
  assert(not pcall(load, '{{"a","one",desc={}}}'))
  assert(not pcall(read, root .. "/not-found"))

  -- 确认同一实际按键改用等价写法后不会被清理掉。
  local function rhs(lhs) return vim.fn.maparg("<leader>" .. lhs, "n") end
  assert(rhs("Q<Space>") == "" and rhs("Q1") == "" and rhs("Q2") == "")
  local old = load('{{"Q<Space>","one"},{"Q1","left"}}')
  local active = apply({}, old)
  local new = load('{{"Q ","two"},{"Q1","left"}}')
  assert(old["n:<leader>Q<Space>"].id == new["n:<leader>Q "].id)
  active = apply(active, new)
  assert(rhs("Q<Space>") == "two")

  -- 在更新和新增都完成后让删除失败，检查旧值和新增的键都被还原。
  local pending = load('{{"Q<Space>","three"},{"Q2","right"}}')
  local delete = vim.keymap.del
  vim.keymap.del = function(mode, lhs)
    if lhs == "<leader>Q1" then error("模拟删除失败") end
    return delete(mode, lhs)
  end
  local ok, err = pcall(apply, active, pending)
  vim.keymap.del = delete
  assert(not ok and tostring(err):find("模拟删除失败"))
  assert(rhs("Q<Space>") == "two" and rhs("Q1") == "left" and rhs("Q2") == "")
  active = apply(active, pending)
  assert(rhs("Q<Space>") == "three" and rhs("Q1") == "" and rhs("Q2") == "right")
  apply(active, {})
  assert(rhs("Q<Space>") == "" and rhs("Q2") == "")

  local folder = root .. "/q-查询/x-选区"
  vim.fn.mkdir(folder, "p")
  vim.fn.writefile({ 'return {{"t","first"},{"<leader>r","second",mode="x"}}' }, folder .. "/actions.lua")
  local menu = load("{}")
  assert(menu["n:<leader>q"].desc == "查询" and menu["x:<leader>qx"].desc == "选区")
  assert(menu["n:<leader>qxt"].rhs == "first" and menu["x:<leader>r"].rhs == "second")
  assert(not pcall(load, '{{"q","与目录冲突"}}'))
  return count
end
