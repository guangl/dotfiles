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
    if name == "editor.textobjects" and old and old.detach then old.detach() end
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
  if name == "project.session" then require("config.keymap_menu").refresh() end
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
  "database/dm_completion", "editor/textobjects", "project/session",
}) do
  handlers["lua/" .. path .. ".lua"] = setup_module
end

-- 功能模块被菜单、命令和其他模块引用。保留已有表的身份，重新绑定直接引用的函数。
local function action(file, path)
  local name = path:sub(5, -5):gsub("/", ".")
  local old, fresh = package.loaded[name], dofile(file)
  assert(type(fresh) == "table" or type(fresh) == "function", "模块必须返回表或函数")
  assert(not old or type(old) == type(fresh), "模块返回类型改变，需要重启")
  if type(old) == "table" then
    for k, v in pairs(old) do
      if type(v) == "function" then assert(type(fresh[k]) == "function", "缺少原有接口：" .. k) end
    end
  end
  local function replace(target, source)
    for k in pairs(target) do target[k] = nil end
    for k, v in pairs(source) do target[k] = v end
  end
  local backup
  if type(old) == "table" then
    backup = vim.tbl_extend("force", {}, old)
    replace(old, fresh)
  else
    package.loaded[name] = fresh
  end
  local function bind()
    require("config.keymap_menu").refresh()
    if name == "editor.format" or name == "files.navigation" then require("config.commands").setup() end
  end
  local ok, err = pcall(bind)
  if not ok then
    if backup then replace(old, backup) else package.loaded[name] = old end
    pcall(bind)
    error(err)
  end
end

for _, path in ipairs({
  "editor/buffer", "editor/format", "editor/log_search", "editor/selection", "editor/text", "editor/time",
  "files/encoding", "files/navigation", "files/query",
  "database/formatter", "database/placeholders", "database/values", "database/dm_params",
}) do
  handlers["lua/" .. path .. ".lua"] = action
end

-- 项目内新增的简单功能模块也可在下一次调用时使用。
for _, file in ipairs(vim.fn.globpath(root, "lua/project/*.lua", false, true)) do
  local path = vim.fs.relpath(root, file)
  handlers[path] = handlers[path] or action
end

handlers["lua/ui/dashboard.lua"] = function(file) require("config.reload_plugins").dashboard(file) end
handlers["lua/config/reload_plugins.lua"] = function(file)
  local mod = dofile(file)
  assert(type(mod.apply) == "function" and type(mod.dashboard) == "function", "插件重载模块无效")
  package.loaded["config.reload_plugins"] = mod
end
for _, file in ipairs(vim.fn.globpath(root, "lua/language/*.lua", false, true)) do
  handlers[vim.fs.relpath(root, file)] = function(path) require("language.tools.servers").reload(path) end
end
for _, file in ipairs(vim.fn.globpath(root, "lua/*/plugins/*.lua", false, true)) do
  local path = vim.fs.relpath(root, file)
  handlers[path] = handlers[path] or function(source) return require("config.reload_plugins").apply(source) end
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
  local files, seen, failed = {}, {}, {}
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
  local function refresh(file, saved)
    local path = files[file]
    if not path then return end
    local content = read(file)
    if not content or (content == seen[file] and not (saved and failed[file])) then return end
    seen[file] = content
    local ok, err = pcall(handlers[path], file, path)
    failed[file] = not ok
    if ok then
      vim.notify("已热加载 " .. path .. (err and " · " .. err or ""), vim.log.levels.INFO)
    else
      vim.notify(tostring(err), vim.log.levels.ERROR, { title = "重载失败 · " .. path })
    end
  end
  api.nvim_create_autocmd("BufWritePost", {
    -- 用一个回调分派，未登记的绝对路径会直接跳过。
    group = group, pattern = "*",
    callback = function(ev) refresh(ev.match, true) end,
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
