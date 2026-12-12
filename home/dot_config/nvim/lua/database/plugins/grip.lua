return {
  "joryeugene/dadbod-grip.nvim",
  commit = "e4325f0fc5c5f5d19d3e4785ec9c4861444352c7",
  lazy = false,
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
    for _, kind in ipairs({ "duckdb", "postgresql" }) do
      local adapter = require("dadbod-grip.adapters." .. kind)
      local original = adapter.query
      adapter.query = function(sql, url, opts)
        return bound.query(sql, url, opts, original)
      end
    end
  end,
}
