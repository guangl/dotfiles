-- 只保存可重新打开的项目文件和窗口布局。恢复前检查未保存的编辑，排除临时面板和数据库缓冲区。
local M = {}
local api, fn = vim.api, vim.fn
local sessions = require("resession")
local util = require("resession.util")
local files = require("resession.files")
local command = require("project.command")
local temporary = ".pending-" .. fn.getpid()
local saving = {}

local function notice(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "项目会话" })
end

local function project(dir)
  local config = fn.stdpath("config")
  if vim.fs.relpath(config, dir) then return config end
  local git = vim.fs.root(dir, ".git")
  if git then return git end
  local cwd = fn.getcwd()
  local use_cwd = cwd ~= vim.env.HOME and cwd ~= "/" and vim.fs.relpath(cwd, dir)
  return command.root(dir, use_cwd and cwd or dir)
end

local function current()
  local file = api.nvim_buf_get_name(0)
  if vim.bo.buftype == "" and file ~= "" then return project(vim.fs.dirname(file)) end
  return project(vim.b.run_project_root or fn.getcwd())
end

local function readable(path)
  local stat = vim.uv.fs_stat(path)
  return stat and stat.type == "file" and stat.size <= 1.5 * 1024 * 1024 and fn.filereadable(path) == 1
end

-- 会话记录文件路径和布局，不保存编辑正文。跳过只存在于当前进程中的面板和临时查询。
local function eligible(buf)
  local bo = vim.bo[buf]
  if not bo.buflisted or bo.buftype ~= "" or bo.filetype == "bigfile" or vim.b[buf].db then return end
  if bo.filetype == "gitcommit" or bo.filetype == "gitrebase" then return end
  local path = api.nvim_buf_get_name(buf)
  if path ~= "" and readable(path) then return project(vim.fs.dirname(path)) end
end

-- 过滤空标签、已消失的文件及保存后变大的日志。保留嵌套分屏和有效窗口的焦点。
local function prune(data)
  local keep, visible, first, active = {}, {}, nil, false
  data.buffers = vim.tbl_filter(function(buf)
    if not readable(buf.name) then return false end
    keep[buf.name] = true
    return true
  end, data.buffers)
  local function visit(node)
    if not node then return end
    if node[1] == "leaf" then
      local win = node[2]
      if not keep[win.bufname] then return end
      visible[win.bufname] = true
      win.cwd = nil
      first = first or win
      active = active or win.current
      return node
    end
    local children = {}
    for _, child in ipairs(node[2]) do children[#children + 1] = visit(child) end
    if #children == 1 then return children[1] end
    if #children > 1 then return { node[1], children } end
  end
  data.tabs = vim.tbl_filter(function(tab)
    tab.wins = visit(tab.wins)
    tab.cwd = nil
    return tab.wins ~= nil
  end, data.tabs)
  if first and not active then first.current = true end
  if first then return visible end
end

-- 插件在保存/恢复期间会临时关闭事件。磁盘故障时也要恢复编辑器选项。
local function staged(action)
  local path = util.get_session_file(temporary)
  local ignore, shortmess = vim.o.eventignore, vim.o.shortmess
  local ok, result = pcall(action, path)
  vim.o.eventignore, vim.o.shortmess = ignore, shortmess
  saving = {}
  vim.uv.fs_unlink(path)
  if not ok then
    notice("会话操作失败，" .. tostring(result), vim.log.levels.ERROR)
    return false
  end
  return result
end

local function save(root, buffers)
  return staged(function(path)
    saving = buffers
    fn.mkdir(util.get_session_dir(), "p", 448)
    sessions.save(temporary, { attach = false, notify = false })
    local data = files.load_json_file(path)
    data.global.cwd = root
    if not prune(data) then return false end
    assert(fn.writefile({ vim.json.encode(data) }, path, "s") == 0)
    assert(vim.uv.fs_rename(path, util.get_session_file(fn.sha256(root))))
    return true
  end)
end

function M.save(automatic)
  local groups, visible = {}, {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    local root = eligible(buf)
    if root then
      groups[root] = groups[root] or {}
      groups[root][buf] = true
      if #fn.win_findbuf(buf) > 0 then visible[root] = true end
    end
  end
  local root = current()
  if automatic then
    -- 先存其他项目，当前项目最后更新。只剩主页时不覆盖上次的布局。
    for dir in pairs(visible) do
      if dir ~= root then save(dir, groups[dir]) end
    end
  end
  if not visible[root] then
    if not automatic then notice("当前项目没有可保存的文件窗口") end
    return false
  end
  local ok = save(root, groups[root])
  if ok and not automatic then notice("已保存 " .. fn.fnamemodify(root, ":~")) end
  return ok
end

local function history()
  local items = {}
  for _, name in ipairs(sessions.list()) do
    if name:match("^%x+$") then
      local path = util.get_session_file(name)
      local ok, data = pcall(files.load_json_file, path)
      local root = ok and vim.tbl_get(data, "global", "cwd")
      local stat = vim.uv.fs_stat(path)
      if stat and type(root) == "string" and fn.sha256(root) == name and fn.isdirectory(root) == 1 then
        items[#items + 1] = { root = root, time = stat.mtime }
      end
    end
  end
  table.sort(items, function(a, b)
    if a.time.sec == b.time.sec then return a.time.nsec > b.time.nsec end
    return a.time.sec > b.time.sec
  end)
  return items
end

-- 只替换完全由本次恢复文件组成的旧标签，混有其他文件、终端或草稿的标签保留。
-- 恢复前先确定哪些标签可以被替换，避免连带关闭其他项目的窗口。
local function replaced_tabs(keep)
  return vim.tbl_filter(function(tab)
    for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
      local buf = api.nvim_win_get_buf(win)
      if vim.bo[buf].buftype ~= "" or not keep[api.nvim_buf_get_name(buf)] then return false end
    end
    return true
  end, api.nvim_list_tabpages())
end

function M.restore(root)
  root = root or current()
  local source = util.get_session_file(fn.sha256(root))
  if not vim.uv.fs_stat(source) then
    notice("当前项目尚未保存会话")
    return false
  end
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if vim.bo[buf].modified and (vim.bo[buf].buftype == "" or vim.bo[buf].buftype == "acwrite") then
      notice("有未保存的修改，请处理后再恢复会话", vim.log.levels.WARN)
      return false
    end
  end
  return staged(function(path)
    local data = files.load_json_file(source)
    local keep = data.global.cwd == root and fn.isdirectory(root) == 1 and prune(data)
    if not keep then
      notice("会话中没有可恢复的文件", vim.log.levels.WARN)
      return false
    end
    -- 只设置新标签的目录，不切换其他项目的工作目录，也不强制删除旧缓冲区。
    data.tab_scoped = true
    for _, tab in ipairs(data.tabs) do tab.cwd = root end
    files.write_json_file(path, data)
    local old = replaced_tabs(keep)
    if vim.bo.filetype == "snacks_dashboard" then
      -- 在 resession 临时屏蔽事件前关闭主页，让 Snacks 恢复状态栏和标签栏。
      vim.cmd.enew()
    elseif api.nvim_buf_get_name(0) == "" and vim.bo.filetype ~= "" then
      vim.cmd.tabnew()
    end
    sessions.load(temporary, { reset = false, attach = false })
    for _, tab in ipairs(old) do
      if api.nvim_tabpage_is_valid(tab) and tab ~= api.nvim_get_current_tabpage() then
        vim.cmd.tabclose({ args = { tostring(api.nvim_tabpage_get_number(tab)) } })
      end
    end
    notice("已恢复 " .. fn.fnamemodify(root, ":~"))
    return true
  end)
end

function M.last()
  local item = history()[1]
  if item then return M.restore(item.root) end
  notice("暂无可恢复的会话")
end

function M.pick()
  local items = history()
  if #items == 0 then return notice("暂无可恢复的会话") end
  vim.ui.select(items, {
    prompt = "恢复项目会话",
    format_item = function(item)
      return os.date("%m-%d %H:%M  ", item.time.sec) .. fn.fnamemodify(item.root, ":~")
    end,
  }, function(item)
    if item then M.restore(item.root) end
  end)
end

function M.setup()
  sessions.setup({
    dir = "sessions-personal",
    load_order = "filename", -- history 统一按纳秒时间排序，不重复查询文件状态。
    options = { "buflisted", "filetype", "readonly" },
    buf_filter = function(buf) return saving[buf] == true end,
  })
  sessions.get_current() -- 触发插件的延迟初始化，再禁用会写入搜索结果正文的默认扩展。
  require("resession.config").extensions = {}
  api.nvim_create_autocmd("VimLeavePre", {
    group = api.nvim_create_augroup("SaveProjectSessions", { clear = true }),
    callback = function()
      if #api.nvim_list_uis() > 0 and vim.v.dying == 0 and vim.v.exiting == 0 then M.save(true) end
    end,
  })
end

M.current_root = current

return M
