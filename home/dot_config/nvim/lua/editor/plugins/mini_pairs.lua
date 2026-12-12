-- 分别管理插入模式、命令行和终端的自动配对。修改 enabled 可按模式开关，事件表决定何时注册。
local enabled = {
  insert = true,
  command = true,
  terminal = true,
}

local modes = {
  insert = { id = "i", event = "InsertEnter" },
  command = { id = "c", event = "CmdlineEnter" },
  terminal = { id = "t", event = "TermEnter" },
}

-- 关闭某个模式时，清理 mini.pairs 在该模式下创建的映射。
local function clear_mode(plugin, mode)
  for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
    local rhs = map.rhs or ""
    local info = plugin.config.mappings[map.lhs]

    if info and vim.startswith(rhs, "v:lua.MiniPairs.") then
      plugin.unmap(mode, map.lhs, info.pair)
    elseif rhs == "v:lua.MiniPairs.bs()" or rhs == "v:lua.MiniPairs.cr()" then
      vim.keymap.del(mode, map.lhs)
    end
  end
end

local function setup(plugin)
  for name, mode in pairs(modes) do
    if not enabled[name] then
      clear_mode(plugin, mode.id)
    end
  end

  plugin.setup({ modes = enabled })

  -- Picker 的局部回车会让 mini.pairs 跳过全局映射。只补缺失的全局键，
  -- 搜索框仍优先使用自己的确认键，也保留用户已有的全局映射。
  if enabled.insert and vim.fn.maparg("<CR>", "i", false, true).buffer == 1 then
    for _, map in ipairs(vim.api.nvim_get_keymap("i")) do
      if map.lhs == "<CR>" then return end
    end
    vim.keymap.set("i", "<CR>", "v:lua.MiniPairs.cr()", {
      expr = true, replace_keycodes = false, silent = true, desc = "MiniPairs <CR>",
    })
  end
end

local function configure()
  local group = vim.api.nvim_create_augroup("LoadMiniPairs", { clear = true })

  -- 插件已经加载时，直接应用最新开关。
  local loaded = package.loaded["mini.pairs"]
  if loaded then
    setup(loaded)
    return
  end

  -- 插件尚未加载时，只监听已开启的模式。
  local events = {}
  for name, mode in pairs(modes) do
    if enabled[name] then
      table.insert(events, mode.event)
    end
  end

  if #events > 0 then
    vim.api.nvim_create_autocmd(events, {
      group = group,
      callback = function()
        -- 任一模式首次触发后，其余模式也不必再监听。
        vim.api.nvim_clear_autocmds({ group = group })
        setup(require("mini.pairs"))
      end,
    })
  end
end

return {
  "nvim-mini/mini.pairs",
  lazy = true,
  init = configure,
}
