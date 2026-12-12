-- 在实际缓冲区中触发文本对象按键，验证选择范围及移动后的位置。
local api, fn = vim.api, vim.fn

local function mapped(lhs, mode)
  return fn.maparg(lhs, mode or "n", false, true).buffer == 1
end

local function keys(sequence, row, col)
  if row then api.nvim_win_set_cursor(0, { row, col or 0 }) end
  api.nvim_feedkeys(vim.keycode(sequence), "mx", false)
end

-- smoke.lua 在 VimEnter 前执行，启动阶段不会自动发出 OptionSet。
local function startup_option(name)
  if vim.v.vim_did_enter == 0 then
    api.nvim_exec_autocmds("OptionSet", { group = "EditorTextobjects", pattern = name, modeline = false })
  end
end

local function check_lua()
  local lines = {
    "local function one(alpha, bravo)",
    "  return alpha + bravo",
    "end",
    "local function two()",
    "  return 2",
    "end",
  }
  api.nvim_buf_set_lines(0, 0, -1, true, lines)
  -- 模拟首次打开时解析器尚未安装，异步安装完成后再启动高亮。
  local get = vim.treesitter.query.get
  vim.treesitter.query.get = function(lang, group, ...)
    if group ~= "textobjects" then return get(lang, group, ...) end
  end
  vim.bo.filetype = "lua"
  vim.treesitter.query.get = get
  assert(not mapped("af", "x"))
  vim.treesitter.stop()
  vim.treesitter.start(0, "lua")
  startup_option("syntax")
  assert(mapped("af", "x") and mapped("if", "o") and not mapped("ac", "x"))
  assert(mapped("a?", "x") and mapped("io", "o") and mapped("ik", "x"))
  keys('vaf"zy', 1)
  assert(fn.getreg("z") == table.concat(lines, "\n", 1, 3))
  keys('vif"zy', 1)
  assert(fn.getreg("z") == "return alpha + bravo")
  keys('via"zy', 1, 20)
  assert(fn.getreg("z") == "alpha")
  keys("]f", 1)
  assert(fn.line(".") == 4)
  keys("[f")
  assert(fn.line(".") == 1)
  keys("]a]a")
  assert(fn.col(".") == 27)
  keys("[a")
  assert(fn.col(".") == 20)
  keys(">A")
  assert(api.nvim_get_current_line() == "local function one(bravo, alpha)")
  keys("<A")
  assert(api.nvim_get_current_line() == lines[1])
  keys('"zyia', 1, 26)
  assert(fn.getreg("z") == "bravo")
  keys('"_ciafoo<Esc>', 1, 19)
  assert(api.nvim_get_current_line() == "local function one(foo, bravo)")
  keys('"_daa', 1, 24)
  assert(api.nvim_get_current_line() == "local function one(foo)")
  vim.treesitter.stop()
end

local function check_sql()
  if not pcall(vim.treesitter.language.add, "sql") then return end
  vim.bo.filetype = "sql"
  local sql = "SELECT round(price, 2) FROM products;"
  api.nvim_buf_set_lines(0, 0, -1, true, { sql, "SELECT 1;" })
  vim.treesitter.start(0, "sql")
  assert(mapped("ak", "x") and mapped("ia", "o"))
  keys('vak"zy', 1, 10)
  assert(fn.getreg("z") == sql, fn.getreg("z"))
  keys('vik"zy', 1, 10)
  assert(fn.getreg("z") == sql:sub(1, -2))
  keys("]k", 1)
  assert(fn.line(".") == 2)
  keys('via"zy', 1, 14)
  assert(fn.getreg("z") == "price", fn.getreg("z"))
  keys(">A", 1, 14)
  assert(api.nvim_get_current_line() == "SELECT round(2, price) FROM products;")
  keys('"_daa', 1, 18)
  assert(api.nvim_get_current_line() == "SELECT round(2) FROM products;")
  vim.treesitter.stop()
end

local function check_scope()
  local custom = function() end
  vim.keymap.set("n", "]f", custom, { buffer = 0 })
  for _, ft in ipairs({ "bigfile", "text", "log" }) do
    vim.bo.filetype = ft
    assert(not mapped("af", "o") and not mapped("]a") and not mapped(">A"))
    vim.bo.filetype = "lua"
    assert(mapped("]a") and fn.maparg("]f", "n", false, true).callback == custom)
  end
  vim.bo.buftype = "nofile"
  startup_option("buftype")
  assert(not mapped("af", "x") and not mapped("[f"))
  vim.bo.buftype = ""
  startup_option("buftype")
  assert(mapped("af", "x") and mapped("[f"))
  local ok, query = pcall(vim.treesitter.query.get, "python", "textobjects")
  if ok and query then
    api.nvim_buf_set_lines(0, 0, -1, true, { "class Foo:", "    pass" })
    vim.bo.filetype = "python"
    keys('vac"zy', 1)
    assert(fn.getreg("z") == "class Foo:\n    pass")
  end
end

return function()
  vim.cmd.tabnew()
  local buf = api.nvim_get_current_buf()
  vim.bo.undofile = false
  local saved = fn.getreginfo("z")
  check_lua()
  check_scope()
  check_sql()
  fn.setreg("z", saved)
  api.nvim_buf_delete(buf, { force = true })
end
