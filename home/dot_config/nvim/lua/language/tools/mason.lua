-- 将包安装结果交回服务启用流程。注册表刷新和实际安装都可能异步结束。
local registry = require("mason-registry")
local pending = {}

local function ensure_package(package_name, done)
  local pkg = registry.get_package(package_name)
  if pkg:is_installing() then
    -- 也可能由 :Mason 手动发起，复用同一次安装。
    local handle = pkg:get_install_handle():get()
    handle:once("closed", vim.schedule_wrap(function() done(pkg:is_installed()) end))
  elseif pkg:is_installed() then
    done(true)
  else
    vim.notify("正在安装语言服务器：" .. package_name)
    pkg:install({}, vim.schedule_wrap(done))
  end
end

return function(name, package_name)
  if pending[name] then return end
  pending[name] = true

  local function finish(success, reason)
    pending[name] = nil
    if success then
      vim.lsp.enable(name)
    else
      vim.notify(
        ("安装 %s 失败：%s。可用 :MasonLog 查看详情。"):format(package_name, tostring(reason or "Mason 未完成安装")),
        vim.log.levels.ERROR
      )
    end
  end

  local function refreshed()
    local ok, err = pcall(ensure_package, package_name, finish)
    if not ok then finish(false, err) end
  end
  local ok, err = pcall(registry.refresh, vim.schedule_wrap(refreshed))
  if not ok then finish(false, err) end
end
