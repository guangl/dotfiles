-- 管理 Cargo 运行参数预设。拆分参数时识别引号和转义，保留参数中有意义的空格。
local M = {}
local fn = vim.fn
local function warn(msg) vim.notify(msg, vim.log.levels.WARN) end

-- 只分词，不经过 shell。保留空参数、拼接引号和普通路径中的反斜线。
-- 把输入拆成独立参数，带引号的空格属于参数值，无需交给 shell 再次解析。
function M.split(text)
  local args, word, quote = {}, nil, nil
  local i = 1
  while i <= #text do
    local c, next_char = text:sub(i, i), text:sub(i + 1, i + 1)
    if c == "\\" and quote ~= "'" and
        (next_char == '"' or next_char == "\\" or (not quote and next_char:match("[%s']"))) then
      word = (word or "") .. next_char
      i = i + 1
    elseif quote then
      if quote == c then quote = nil else word = word .. c end
    elseif c == '"' or c == "'" then
      word, quote = word or "", c
    elseif c:match("%s") then
      if word then table.insert(args, word) end
      word = nil
    else
      word = (word or "") .. c
    end
    i = i + 1
  end
  if quote then return nil, "参数中的引号未闭合" end
  if word then table.insert(args, word) end
  return args
end

local function path(root)
  return vim.fs.joinpath(fn.stdpath("data"), "rust-args", fn.sha256(root) .. ".json")
end

local function read(root)
  local file = path(root)
  if not vim.uv.fs_stat(file) then return { profiles = vim.empty_dict() } end
  local ok, data = pcall(function()
    local value = vim.json.decode(table.concat(fn.readfile(file), "\n"))
    assert(type(value.profiles) == "table")
    for name, text in pairs(value.profiles) do
      assert(type(name) == "string" and type(text) == "string")
    end
    assert(not value.active or value.profiles[value.active])
    return value
  end)
  if ok then return data end
  warn("无法读取 Rust 参数配置：" .. file)
end

local function save(root, data)
  local file = path(root)
  local tmp = file .. "." .. fn.getpid()
  local ok, err = pcall(function()
    fn.mkdir(vim.fs.dirname(file), "p", 448)
    assert(fn.writefile({ vim.json.encode(data) }, tmp) == 0)
    assert(vim.uv.fs_chmod(tmp, 384))
    assert(vim.uv.fs_rename(tmp, file))
  end)
  if ok then return true end
  fn.delete(tmp)
  warn("保存 Rust 参数失败：" .. tostring(err))
end

function M.command(root)
  local data = read(root)
  if not data then return end
  local args, err = M.split(data.profiles[data.active] or "")
  if not args then return warn(err) end
  local cmd = { "cargo", "run" }
  if #args > 0 then vim.list_extend(cmd, { "--", unpack(args) }) end
  return cmd, data.active
end

local function edit(root, data, name)
  vim.ui.input({ prompt = "程序参数 · " .. name .. "：", default = data.profiles[name] or "" }, function(text)
    if not text then return end
    local args, err = M.split(text)
    if not args then return warn(err) end
    data.profiles[name], data.active = text, name
    if save(root, data) then vim.notify("已启用参数配置「" .. name .. "」，按空格 rr 运行") end
  end)
end

local function create(root, data)
  vim.ui.input({ prompt = "新建 Rust 参数配置：" }, function(name)
    if not name then return end
    name = vim.trim(name)
    if name == "" or name == "无参数" then return warn("请换一个配置名称") end
    if data.profiles[name] then return warn("配置已存在：" .. name) end
    edit(root, data, name)
  end)
end

function M.manage(action)
  local buf = vim.api.nvim_get_current_buf()
  local root = require("project.command").root(vim.fs.dirname(vim.api.nvim_buf_get_name(buf)) or fn.getcwd())
  if fn.filereadable(root .. "/Cargo.toml") == 0 then return warn("未找到 Cargo.toml") end
  local data = read(root)
  if not data then return end
  if action == "new" then return create(root, data) end
  if action == "edit" then
    if data.active then return edit(root, data, data.active) end
    return create(root, data)
  end

  local names = vim.tbl_keys(data.profiles)
  table.sort(names)
  local remove = action == "delete"
  if not remove then table.insert(names, 1, "无参数") end
  if #names == 0 then return warn("没有可删除的参数配置") end
  vim.ui.select(names, {
    prompt = remove and "删除 Rust 参数配置" or "选择参数并运行",
    format_item = function(name)
      local mark = name == (data.active or "无参数") and "● " or "  "
      return mark .. name .. "  " .. (data.profiles[name] or "")
    end,
  }, function(name)
    if not name then return end
    if remove then
      if fn.confirm("删除参数配置「" .. name .. "」？", "取消\n删除", 1) ~= 2 then return end
      data.profiles[name] = nil
      if data.active == name then data.active = nil end
      if save(root, data) then vim.notify("已删除参数配置「" .. name .. "」") end
      return
    end
    if vim.api.nvim_get_current_buf() ~= buf then return warn("当前文件已切换，已取消运行") end
    data.active = name ~= "无参数" and name or nil
    if save(root, data) then require("project.run").run() end
  end)
end

return M
