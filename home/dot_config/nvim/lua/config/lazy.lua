-- 把插件安装到独立的 lazy-personal 目录。首次启动才下载管理器，后续启动直接加入运行路径。
local M = {}
local started = false
local root = vim.fn.stdpath("data") .. "/lazy-personal"
local manager = root .. "/lazy.nvim"

local function bootstrap()
  if not vim.uv.fs_stat(manager) then
    vim.fn.mkdir(root, "p")
    local result = vim.fn.system({
      "git",
      "clone",
      "--filter=blob:none",
      "--branch=stable",
      "https://github.com/folke/lazy.nvim.git",
      manager,
    })

    if vim.v.shell_error ~= 0 then error("安装 lazy.nvim 失败:\n" .. result) end
  end

  vim.opt.rtp:prepend(manager)
end

-- 每个功能目录中的 plugins/ 都是一个独立的 lazy.nvim 导入来源。
local function plugin_specs()
  local specs = {}
  local lua_dir = vim.fs.joinpath(vim.fn.stdpath("config"), "lua")
  for feature, kind in vim.fs.dir(lua_dir) do
    if kind == "directory" and vim.fn.isdirectory(vim.fs.joinpath(lua_dir, feature, "plugins")) == 1 then
      specs[#specs + 1] = { import = feature .. ".plugins" }
    end
  end
  -- 固定导入顺序，避免文件系统枚举顺序改变插件合并结果。
  table.sort(specs, function(a, b) return a.import < b.import end)
  return specs
end

function M.setup()
  if started then return end
  bootstrap()
  -- 保存通知由 config.reload 统一给出，保留 lazy 对插件声明的重新索引。
  require("lazy").setup({ root = root, spec = plugin_specs(), change_detection = { notify = false } })
  started = true
end

return M
