local M = {}
local api = vim.api

-- 重新加载的模块必须成功完成初始化，才替换 require 缓存。
local function setup_module(file, relative)
  local name = relative:gsub("%.lua$", ""):gsub("/", ".")
  local module = dofile(file)
  module.setup()
  package.loaded[name] = module
end

local handlers = {
  ["config/options.lua"] = setup_module,
  ["config/reload.lua"] = setup_module,
  ["editor/plugins/mini_pairs.lua"] = function(file) dofile(file).init() end,
  ["ui/plugins/tokyonight.lua"] = function(file) dofile(file).config() end,
  ["editor/plugins/blink_cmp.lua"] = function(file)
    require("editor.blink_reload").reload(file)
    vim.notify("补全配置已加载", vim.log.levels.INFO, { title = "blink.cmp" })
  end,
}

function M.setup()
  local group = api.nvim_create_augroup("ReloadNvimConfig", { clear = true })
  for relative, apply in pairs(handlers) do
    local file = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", relative)
    api.nvim_create_autocmd("BufWritePost", {
      group = group,
      pattern = file,
      callback = function()
        local ok, err = pcall(apply, file, relative)
        if not ok then vim.notify(tostring(err), vim.log.levels.ERROR, { title = "重载失败 · " .. relative }) end
      end,
    })
  end
end

return M
