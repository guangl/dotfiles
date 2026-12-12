-- 显式语言配置优先。其他文件类型等 Mason 索引就绪后再匹配，等待期间记录缓冲区及原文件类型。
local filetype = require("language.tools.filetype")
local servers = require("language.tools.servers")
local install = require("language.tools.mason")
local M = {}

local function activate(entry, catalog)
  if not entry
      or entry.name == "rust_analyzer"
      or vim.lsp.is_enabled(entry.name) then
    return
  end

  local name = entry.name

  if not servers.configured[name] then
    -- 一次设置该服务器在目录中胜出的所有类型，避免异步刷新后漏掉同时打开的文件。
    local types = {}

    for ft, selected in pairs(catalog) do
      if selected.name == name
          and not servers.explicit[ft] then
        table.insert(types, ft)
      end
    end

    table.sort(types)
    vim.lsp.config(name, { filetypes = types })
  end

  local cmd = servers.executable(entry)

  if cmd and vim.fn.executable(cmd) == 1 then
    vim.lsp.enable(name)
  else
    install(name, entry.package)
  end
end

function M.setup()
  servers.setup()
  local catalog, waiting

  -- 多个缓冲区共享一次注册表刷新，回调只处理文件类型仍与请求时相同的缓冲区。
  local function on_refresh()
    local buffers = waiting
    waiting = nil
    local entries = servers.build_catalog()

    if not next(entries) then
      vim.notify("无法读取 Mason 语言服务器索引，请查看 :MasonLog", vim.log.levels.WARN)
      return
    end
    catalog = entries

    for buf, ft in pairs(buffers) do
      if filetype.current(buf) == ft then activate(catalog[ft], catalog) end
    end
  end

  filetype.on_open("InstallLspOnFileType", function(buf, ft)
    if servers.explicit[ft] or catalog then
      activate(servers.explicit[ft] or catalog[ft], catalog)
    elseif waiting then
      waiting[buf] = ft
    else
      waiting = { [buf] = ft }
      require("mason-registry").refresh(vim.schedule_wrap(on_refresh))
    end
  end)
end

return M
