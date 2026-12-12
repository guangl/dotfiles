-- 协调语言工具和解析器安装。先检查本机已有程序，再为缺失项选择安装渠道。
local M = {}
local running = false

-- 包名与命令名不总是相同。已有系统工具或 Mason 工具均可复用。
local formulas = {
  fd = "fd",
  rg = "ripgrep",
  fzf = "fzf",
  jq = "jq",
  yq = "yq",
  yazi = "yazi",
  ["tree-sitter"] = "tree-sitter-cli",
}

local function missing_formulas()
  local missing = {}
  for cmd, formula in pairs(formulas) do
    if vim.fn.executable(cmd) == 0 then table.insert(missing, formula) end
  end
  table.sort(missing)
  return missing
end

local function install_languages()
  local servers = require("language.tools.servers")
  local treesitter = require("language.tools.treesitter")
  local packages = {}
  for _, entry in ipairs(servers.list) do
    if vim.fn.executable(servers.executable(entry) or entry.package) == 0 then
      table.insert(packages, entry.package)
    end
  end

  local missing = treesitter.missing(servers.explicit)
  if #packages > 0 then vim.cmd.MasonInstall({ args = packages }) end
  vim.notify(
    ("缺少的语言服务器：%d；缺少的解析器：%d。"):format(#packages, #missing),
    vim.log.levels.INFO,
    { title = "环境安装检查" }
  )
  if #missing == 0 then return end
  running = true
  treesitter.install(missing, function(failed)
    running = false
    if #failed > 0 then
      vim.notify("解析器安装失败：" .. table.concat(failed, ", "), vim.log.levels.ERROR)
    else
      vim.notify("解析器已就绪：" .. table.concat(missing, ", "))
    end
  end)
end

function M.run()
  if running then return end
  -- 只安装缺失的插件，遵循 lazy-lock.json。
  require("lazy").install({ wait = true, show = false, lockfile = true })
  local missing = missing_formulas()
  if #missing == 0 then return install_languages() end
  if vim.fn.executable("brew") == 0 then
    vim.notify("需要 Homebrew 安装：" .. table.concat(missing, ", "), vim.log.levels.ERROR)
    return install_languages()
  end

  running = true
  vim.notify("正在安装：" .. table.concat(missing, ", "))
  vim.system(
    vim.list_extend({ "brew", "install" }, missing),
    { text = true },
    vim.schedule_wrap(function(result)
      running = false
      if result.code ~= 0 then vim.notify(result.stderr or "Homebrew 安装失败", vim.log.levels.ERROR) end
      install_languages()
    end)
  )
end

return M
