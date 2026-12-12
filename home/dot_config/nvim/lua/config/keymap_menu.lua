-- 监听快捷键目录并刷新 which-key 菜单。目录变化和按键注册分开处理，菜单插件稍后加载也能使用按键。
local M = {}
local read_maps = require("config.keymap_loader")
local apply = require("config.keymap_apply")
local dir = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "keymaps")
local active = {}
local stop_watching

local function refresh_menu()
  -- 已打开的浮窗也要重建按键树。当前分类被删时退出该菜单。
  local state = package.loaded["which-key.state"]
  local menu = state and state.state
  if not menu then return end
  menu.mode:update()
  if not menu.mode.tree:find(menu.node.path) then vim.api.nvim_input("<Esc>") end
end

function M.refresh()
  active = apply(active, read_maps(dir))
  refresh_menu()
end

local function reload()
  local ok, err = pcall(M.refresh)
  if not ok then vim.notify(tostring(err), vim.log.levels.ERROR, { title = "快捷键加载失败" }) end
end

-- 目录结构也决定分组，新增或移动文件时需要重新读取按键定义。
local function watch_directory(group)
  local watcher, watch_err = vim.uv.new_fs_event()
  local timer, timer_err = vim.uv.new_timer()

  local function close()
    if watcher and not watcher:is_closing() then watcher:close() end
    if timer and not timer:is_closing() then timer:close() end
  end

  local function fallback(reason)
    close()
    vim.notify(tostring(reason), vim.log.levels.WARN, { title = "快捷键目录监听失败" })
    vim.api.nvim_create_autocmd("BufWritePost", {
      group = group,
      pattern = "*.lua",
      callback = function(ev)
        if vim.fs.relpath(dir, ev.file) then reload() end
      end,
    })
  end
  if not watcher or not timer then return fallback(watch_err or timer_err) end

  local debounced = vim.schedule_wrap(function()
    if not watcher:is_closing() then reload() end
  end)
  local started, reason = watcher:start(dir, { recursive = true }, function(err)
    if err then
      vim.schedule(function()
        if not watcher:is_closing() then fallback(err) end
      end)
    elseif not timer:is_closing() then
      -- 整个目录移入或移出时，事件可能只带目录名。
      timer:start(80, 0, debounced)
    end
  end)
  if not started then return fallback(reason) end
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, once = true, callback = close })
  return close
end

function M.setup()
  if stop_watching then stop_watching() end
  local group = vim.api.nvim_create_augroup("ReloadLeaderKeymaps", { clear = true })
  stop_watching = watch_directory(group)
  reload()
end

return M
