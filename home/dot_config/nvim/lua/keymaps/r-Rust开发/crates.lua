-- 空格 r 分组。根据光标所在的 Cargo 依赖选择可用版本，更新前检查文件可写性和版本信息是否就绪。
local levels = vim.log.levels

local function update(all)
  local crates = require("crates")
  local buf = vim.api.nvim_get_current_buf()
  if not vim.bo[buf].modifiable then
    return vim.notify("依赖更新失败：当前缓冲区禁止修改", levels.ERROR)
  end
  local cache = require("crates.state").buf_cache[buf]
  if not cache or require("crates.core").throttled_updates[buf] then
    return vim.notify("正在解析 Cargo.toml，请稍后重试", levels.WARN)
  end

  local targets = cache.crates
  if not all then
    local key, dep = require("crates.util").get_crate_on_line(buf)
    if not dep then return vim.notify("请将光标移动到依赖所在行", levels.WARN) end
    targets = { [key] = dep }
  end

  -- crates.nvim 仅为 crates.io 依赖加载版本。缺少信息和获取失败是两种状态。
  local toml = require("crates.toml")
  local before, loading, failed = {}, 0, {}
  for key, dep in pairs(targets) do
    if dep.dep_kind == toml.DepKind.REGISTRY and not dep.registry then
      local info = cache.info[key]
      if not info then
        loading = loading + 1
      elseif not info.vers_match and not info.vers_upgrade then
        table.insert(failed, dep:package())
      elseif info.vers_update and dep.vers then
        before[key] = dep.vers.text
      end
    elseif not all then
      return vim.notify("仅支持直接从 crates.io 获取版本的依赖", levels.WARN)
    end
  end

  if loading > 0 then
    vim.notify(("正在获取 %d 个依赖的信息，请稍后重试"):format(loading), levels.WARN)
  end
  if #failed > 0 then
    vim.notify("获取依赖版本失败：" .. table.concat(failed, "、"), levels.ERROR)
  end
  if not next(before) then
    if loading == 0 and #failed == 0 then vim.notify("当前没有可用的兼容更新") end
    return
  end

  vim.notify(all and "正在更新依赖…" or "正在更新当前依赖…")
  if all then crates.update_all_crates() else crates.update_crate() end

  -- 插件同步改写缓冲区，缓存稍后才刷新。按实际写入的版本统计。
  local _, deps = toml.parse_crates(buf)
  local count, detail = 0, nil
  for _, dep in pairs(deps) do
    local key = dep:cache_key()
    local old = before[key]
    if old and dep.vers and dep.vers.text ~= old then
      count = count + 1
      detail = ("%s 已更新：%s → %s"):format(dep:package(), old, dep.vers.text)
      before[key] = nil
    end
  end
  if count > 0 then
    vim.notify(all and ("已更新 %d 个依赖"):format(count) or detail)
  end
  if next(before) then vim.notify("部分依赖版本未写入，请检查 Cargo.toml", levels.WARN) end
end

local function crate(action)
  return function()
    if vim.fn.expand("%:t") ~= "Cargo.toml" then
      return vim.notify("请在 Cargo.toml 中使用")
    end

    if action == "update_crate" or action == "update_all_crates" then
      local ok, err = pcall(update, action == "update_all_crates")
      if not ok then vim.notify("依赖更新失败：" .. tostring(err), levels.ERROR) end
    else
      require("crates")[action]()
    end
  end
end

return {
  { "v", crate("show_versions_popup"), desc = "查看可用版本" },
  { "f", crate("show_features_popup"), desc = "查看依赖特性" },
  { "d", crate("show_dependencies_popup"), desc = "查看依赖关系" },
  { "u", crate("update_crate"), desc = "更新当前依赖" },
  { "U", crate("update_all_crates"), desc = "更新全部依赖" },
}
