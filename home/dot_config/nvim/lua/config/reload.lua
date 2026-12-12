-- 仅监听 handlers 列出的配置文件。增加热加载入口时，同时考虑如何撤销上一次注册的按键和事件。
local M = {}
local api, uv = vim.api, vim.uv
local root = vim.fn.stdpath("config")
local close

local function invalidate(id)
  local sources = package.loaded["blink.cmp.sources.lib"]
  if not sources then return end
  require("blink.cmp").hide()
  sources.providers[id] = nil
end

local function setup_module(file, path)
  local name = path:sub(5, -5):gsub("/", ".")
  local old = package.loaded[name]
  local fresh = dofile(file)
  assert(type(fresh) == "table" and type(fresh.setup) == "function", "模块缺少 setup()")
  if name == "database.completion" then
    for _, method in ipairs({ "new", "enabled", "get_completions", "signature", "reset", "authenticated" }) do
      assert(type(fresh[method]) == "function", "补全模块缺少 " .. method)
    end
  end

  -- setup 可能已清空同名事件组。失败时用旧模块恢复事件和映射。
  local function apply(mod)
    mod.setup()
    if mod.refresh_buffers then mod.refresh_buffers() end
  end
  local ok, err = pcall(apply, fresh)
  if not ok then
    if old then pcall(apply, old) end
    error(err)
  end
  if name == "config.reload" and old and old.stop then old.stop() end
  package.loaded[name] = fresh
  if name == "database.completion" then
    if old and old.reset then old.reset() end
    invalidate("grip")
  end
  if name == "ui.statusline" or name == "ui.tabline" then vim.cmd.redrawstatus({ bang = true }) end
end

local function snippets(file)
  local data = vim.json.decode(table.concat(vim.fn.readfile(file), "\n"))
  assert(type(data) == "table" and not vim.islist(data), "SQL 模板必须是 JSON 对象")
  for key, entry in pairs(data) do
    assert(type(entry) == "table" and entry.prefix and entry.body, "无效模板 " .. key)
  end
  invalidate("snippets")
end

local function catalog(file)
  -- 验证导入和入口，不读取连接信息，也不连接数据库。
  local python = vim.fn.stdpath("data") .. "/sql-bind/bin/python"
  local check = "import runpy,sys; c=runpy.run_path(sys.argv[1])['Catalog']('duckdb'); assert callable(c.load) and callable(c.respond)"
  local result = vim.system({ python, "-I", "-B", "-c", check, file }, { text = true, timeout = 5000 }):wait()
  assert(result.code == 0, result.stderr or "补全脚本校验失败")
  require("database.completion").reset()
  invalidate("grip")
end

local function bound_query(file)
  local live = require("database.bound_query")
  local fresh = live.reload and live.reload(file) or dofile(file)
  for _, method in ipairs({ "query", "ping", "list_tables", "send_catalog_connection", "reload" }) do
    assert(type(fresh[method]) == "function", "查询模块缺少 " .. method)
  end
  for key in pairs(live) do live[key] = nil end
  for key, value in pairs(fresh) do live[key] = value end
end

local handlers = {
  ["lua/database/bound_query.lua"] = bound_query,
  ["lua/editor/plugins/mini_pairs.lua"] = function(file) dofile(file).init() end,
  ["lua/ui/plugins/tokyonight.lua"] = function(file) dofile(file).config() end,
  ["lua/editor/plugins/blink_cmp.lua"] = function(file) require("editor.blink_reload").reload(file) end,
  ["snippets/sql.json"] = snippets,
  ["scripts/grip_complete.py"] = catalog,
}
for _, path in ipairs({
  "config/options", "config/reload", "config/commands", "ui/tabline", "ui/statusline",
  "editor/log", "files/open", "files/save", "database/editor", "database/completion",
  "database/dm_completion",
}) do
  handlers["lua/" .. path .. ".lua"] = setup_module
end

function M.stop()
  if close then close(); close = nil end
end

-- 可显式应用一个已登记的文件，例如从还没有目录监听的旧会话升级。
function M.apply(path)
  local apply = assert(handlers[path], "不支持热加载 " .. path)
  apply(vim.fs.joinpath(root, path), path)
end

function M.setup(directory)
  M.stop()
  local base = directory or root
  local group = api.nvim_create_augroup("ReloadNvimConfig", { clear = true })
  local files, seen = {}, {}
  local function read(file)
    local handle = io.open(file, "rb")
    if not handle then return end
    local content = handle:read("*a")
    handle:close()
    return content
  end
  for path in pairs(handlers) do
    local file = vim.fs.joinpath(base, path)
    files[file], seen[file] = path, read(file)
  end

  -- 同一次保存可能同时收到 BufWritePost 和多次文件系统事件。
  local function refresh(file)
    local path = files[file]
    if not path then return end
    local content = read(file)
    if not content or content == seen[file] then return end
    seen[file] = content
    local ok, err = pcall(handlers[path], file, path)
    if ok then
      vim.notify("已热加载 " .. path, vim.log.levels.INFO)
    else
      vim.notify(tostring(err), vim.log.levels.ERROR, { title = "重载失败 · " .. path })
    end
  end
  api.nvim_create_autocmd("BufWritePost", {
    group = group, pattern = vim.tbl_keys(files),
    callback = function(ev) refresh(ev.match) end,
  })

  local watcher, timer = uv.new_fs_event(), uv.new_timer()
  local stopped = false
  close = function()
    stopped = true
    if watcher and not watcher:is_closing() then watcher:close() end
    if timer and not timer:is_closing() then timer:close() end
  end
  local scan = vim.schedule_wrap(function()
    for file in pairs(files) do
      if stopped then return end
      refresh(file)
    end
  end)
  local started = watcher and timer and watcher:start(base, { recursive = true }, function(err)
    if not stopped and not err then timer:start(120, 0, scan) end
  end)
  if not started then
    close()
    vim.notify("无法监听外部修改，仍可在 Neovim 中保存后热加载", vim.log.levels.WARN)
  end
  api.nvim_create_autocmd("VimLeavePre", { group = group, once = true, callback = close })
end

return M
