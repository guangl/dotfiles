-- 热加载时保留插件持有的配置表引用。先验证新声明，再按变化范围更新按键、菜单和签名监听。
local M = {}
local api = vim.api
local listening = {}
local sections = { "keymap", "completion", "fuzzy", "sources", "signature", "snippets", "appearance", "cmdline", "term" }
local defaults = { enabled = function() return true end }
local user_enabled

function M.setup(opts)
  -- blink 会复用默认值中的子表。必须在首次合并之前保存一份独立副本。
  local live = require("blink.cmp.config")
  for _, key in ipairs(sections) do defaults[key] = vim.deepcopy(live[key]) end
  user_enabled = opts.enabled or defaults.enabled
  -- 保留插件自己的 enabled() 对宏、终端和缓冲区的检查。
  local config = vim.tbl_extend("force", opts, { enabled = function() return user_enabled() end })
  require("blink.cmp").setup(config)
  for _, key in ipairs({ "cmdline", "term", "signature" }) do listening[key] = live[key].enabled end
end

-- 已加载的窗口会持有子表引用，原地更新才能让已有窗口也看到新设置。
local function replace(dst, src)
  for key in pairs(dst) do
    if src[key] == nil then dst[key] = nil end
  end
  for key, value in pairs(src) do
    if type(value) == "table" and type(dst[key]) == "table" then
      replace(dst[key], value)
    else
      dst[key] = value
    end
  end
end

local function captured(callback, name)
  if type(callback) ~= "function" then return end
  for i = 1, math.huge do
    local key, val = debug.getupvalue(callback, i)
    if not key then return end
    if key == name then return val end
  end
end

-- blink 的映射保存了被覆盖的局部映射，移除旧键时恢复 mini.pairs 等插件的映射。
local function unmap(mode, buf, prefix)
  local maps = buf and api.nvim_buf_get_keymap(buf, mode) or api.nvim_get_keymap(mode)
  for _, map in ipairs(maps) do
    if vim.startswith(map.desc or "", prefix) then
      local prior = captured(captured(map.callback, "fallback"), "buffer_mapping")
      vim.keymap.del(mode, map.lhs, buf and { buffer = buf } or {})
      if prior and ((prior.buffer or 0) > 0) == (buf ~= nil) then
        vim.fn.mapset(mode, false, prior)
      end
    end
  end
end

local function refresh_keys()
  local prefix = require("blink.cmp.keymap.apply").DESC_PREFIX
  for _, event in ipairs(api.nvim_get_autocmds({ event = "InsertEnter" })) do
    if type(event.callback) == "function" and
      debug.getinfo(event.callback, "S").source:match("/blink/cmp/keymap/init%.lua$") then
      api.nvim_del_autocmd(event.id)
    end
  end
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) then
      api.nvim_buf_call(buf, function()
        for _, mode in ipairs({ "i", "s" }) do unmap(mode, buf, prefix) end
      end)
    end
  end
  for _, mode in ipairs({ "c", "t" }) do unmap(mode, nil, prefix) end
  require("blink.cmp.keymap").setup()
end

-- 只重接 completion.setup 注册的监听，保留已有的输入监听和外部订阅。
local function refresh_menu()
  local trigger = require("blink.cmp.completion.trigger")
  local list = require("blink.cmp.completion.list")
  local menu = require("blink.cmp.completion.windows.menu")
  local sources = require("blink.cmp.sources.lib")
  local timers = {}
  for _, emitter in ipairs({ trigger.show_emitter, trigger.hide_emitter,
    sources.completions_emitter, list.show_emitter, list.hide_emitter,
    list.select_emitter, menu.open_emitter }) do
    for i = #emitter.listeners, 1, -1 do
      local callback = emitter.listeners[i]
      if debug.getinfo(callback, "S").source:match("/blink/cmp/completion/init%.lua$") then
        local timer = captured(callback, "loading_timer")
        if timer then timers[timer] = true end
        table.remove(emitter.listeners, i)
      end
    end
  end
  for timer in pairs(timers) do timer:stop(); timer:close() end
  local activate = trigger.activate
  trigger.activate = function() end
  local ok, err = pcall(require("blink.cmp.completion").setup)
  trigger.activate = activate
  if not ok then error(err) end
end

local modes = { cmdline = "on_leave", term = "on_term_leave" }

local function read_config(file)
  local opts = assert(dofile(file).opts, "缺少 blink.cmp opts")
  local live = require("blink.cmp.config")
  local fresh = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts)
  live.validate(fresh)
  live.apply_mode_specific(fresh)
  return fresh
end

local function changes(live, fresh)
  local changed = {
    menu = live.completion.menu.enabled ~= fresh.completion.menu.enabled,
    backend = live.fuzzy.implementation ~= fresh.fuzzy.implementation,
    signature = live.signature.enabled ~= fresh.signature.enabled,
    keys = not vim.deep_equal(live.keymap, fresh.keymap),
  }
  for mode in pairs(modes) do
    if live[mode].enabled ~= fresh[mode].enabled then changed.modes = true end
    if not vim.deep_equal(live[mode].keymap, fresh[mode].keymap) then changed.keys = true end
  end
  return changed
end

local function apply_config(live, fresh)
  local providers = require("blink.cmp.sources.lib").providers
  for id in pairs(providers) do
    if not vim.deep_equal(live.sources.providers[id], fresh.sources.providers[id]) then
      providers[id] = nil
    end
  end
  for _, key in ipairs(sections) do replace(live[key], fresh[key]) end
  user_enabled = fresh.enabled
end

local function listen_modes(live)
  local trigger = require("blink.cmp.completion.trigger")
  for mode, leave in pairs(modes) do
    if live[mode].enabled and not listening[mode] then
      trigger[mode .. "_events"]:listen({
        on_char_added = captured(trigger.activate, "on_char_added"),
        on_cursor_moved = captured(trigger.activate, "on_cursor_moved"),
        [leave] = trigger.hide,
      })
      listening[mode] = true
    end
  end
end

-- 监听器只需安装一次，关闭功能时停用触发器并收起已显示的提示。
local function refresh_signature(live)
  if not live.signature.enabled then
    live.signature.trigger.enabled = false
    require("blink.cmp.signature.trigger").hide()
  elseif not listening.signature then
    require("blink.cmp.signature").setup()
    listening.signature = true
  end
end

local function refresh_backend()
  require("blink.cmp.fuzzy.download").ensure_downloaded(function(err, backend)
    if err then return vim.notify(tostring(err), vim.log.levels.ERROR) end
    require("blink.cmp.fuzzy").set_implementation(backend)
  end)
end

function M.reload(file)
  local live = require("blink.cmp.config")
  local fresh = read_config(file)
  local changed = changes(live, fresh)
  require("blink.cmp").hide()
  apply_config(live, fresh)
  if changed.modes then listen_modes(live) end
  if changed.signature or listening.signature then refresh_signature(live) end
  if changed.menu then refresh_menu() end
  if changed.keys or changed.modes then refresh_keys() end
  if changed.backend then refresh_backend() end
end

return M
