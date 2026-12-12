-- 固定 Grip 版本，因为这里包装了查询入口和适配器注册函数。升级时需核对 open 的参数及各驱动的返回格式。
return {
  "joryeugene/dadbod-grip.nvim",
  commit = "e4325f0fc5c5f5d19d3e4785ec9c4861444352c7",
  -- SQL 文件、DuckDB 的 require 入口和所有原生命令均可首次加载。
  ft = { "sql", "mysql", "plsql" },
  cmd = {
    "Grip", "GripStart", "GripHome", "GripOpen", "GripConnect", "GripQuery", "GripTables",
    "GripSchema", "GripToggle", "GripZoom", "GripZen", "GripFill", "GripSave", "GripLoad",
    "GripHistory", "GripProfile", "GripExplain", "GripAsk", "GripDiff", "GripCreate",
    "GripDrop", "GripRename", "GripProperties", "GripExport", "GripImport", "GripAttach", "GripDetach",
  },
  config = function()
    -- 查询面板和选区共用参数分屏，保留 Grip 的结果窗口选项。
    local grip = require("dadbod-grip")
    local markers = require("database.placeholders")
    local open = grip.open
    grip.open = function(sql, url, opts)
      if opts and opts.from_pad and type(sql) == "string" and markers.kind(url) then
        return require("database.dm_bind").open(sql, url, function(query, conn)
          return open(query, conn, opts)
        end)
      end
      return open(sql, url, opts)
    end
    local registry = require("dadbod-grip.adapters")
    local bound = require("database.bound_query")
    -- 为 Grip 补充额外的驱动和显示名，未列出的协议继续交给原注册表。
    local extra = {
      dameng = { resolve = require("database.dameng"), kind = "dameng", display_name = "达梦 DM8" },
      oracle = { resolve = bound, kind = "oracle", display_name = "Oracle" },
    }
    for _, key in ipairs({ "resolve", "kind", "display_name" }) do
      local original = registry[key]
      registry[key] = function(url)
        local adapter = extra[markers.kind(url)]
        if adapter then return adapter[key] end
        return original(url)
      end
    end
    -- 保存原始查询函数，绑定模块可以在无需接管的情况下回退到原驱动。
    for _, kind in ipairs({ "duckdb", "postgresql" }) do
      local adapter = require("dadbod-grip.adapters." .. kind)
      local original = adapter.query
      adapter.query = function(sql, url, opts)
        return bound.query(sql, url, opts, original)
      end
    end
  end,
}
