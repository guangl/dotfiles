-- 检查显式语言服务、文件类型筛选和解析器选择，避免自动发现覆盖手动指定的配置。
local api = vim.api

local function check_servers()
  local servers = require("language.tools.servers")
  assert(servers.explicit.sql.name == "sqls" and servers.explicit.lua.name == "lua_ls")
  assert(servers.explicit.mysql == servers.explicit.sql)
  assert(servers.executable(servers.explicit.python) == "pylsp")
  assert(servers.executable(servers.explicit.javascript) == "typescript-language-server")
  assert(servers.executable(servers.explicit.yaml) == "yaml-language-server")
  assert(servers.explicit.python.package == "python-lsp-server")
  for _, server in ipairs(servers.list) do
    assert(servers.configured[server.name] and server.package, server.name)
  end

  -- 传入本地索引样本，不刷新 Mason，也不启动服务器。
  local catalog = servers.build_catalog({
    { name = "sqls", neovim = { lspconfig = "sqls" } },
    { name = "json-lsp", neovim = { lspconfig = "jsonls" }, bin = { ["vscode-json-language-server"] = "npm" } },
    { name = "unknown", neovim = { lspconfig = "unknown_test_server" } },
    { name = "not-an-lsp" },
  })
  assert(not catalog.sql and catalog.json.name == "jsonls" and catalog.json.rank == 0)
  assert(servers.executable(catalog.json) == "vscode-json-language-server")
end

local function check_filetypes()
  local current = require("language.tools.filetype").current
  local buf = api.nvim_create_buf(false, false)
  api.nvim_buf_call(buf, function()
    vim.cmd("noautocmd setlocal filetype=sql")
    assert(current(buf) == "sql")
    vim.cmd("noautocmd setlocal filetype=bigfile")
    assert(not current(buf))
    vim.cmd("noautocmd setlocal buftype=nofile filetype=lua")
    assert(not current(buf))
  end)
  api.nvim_buf_delete(buf, { force = true })
  assert(not current(buf))
end

local function check_parsers()
  assert(vim.treesitter.language.get_lang("mysql") == "sql")
  assert(vim.treesitter.language.get_lang("xsl") == "xml")
  local ts = require("nvim-treesitter")
  local tools = require("language.tools.treesitter")
  local install, calls, results = ts.install, {}, {}
  ts.install = function(langs)
    local task = { languages = langs }
    table.insert(calls, task)
    function task:await(callback) self.finish = callback end
    return task
  end
  local function request(i, langs)
    tools.install(langs, function(failed) results[i] = failed end)
  end
  request(1, { "test_parser_a" })
  request(2, { "test_parser_a", "test_parser_b" })
  ts.install = install
  assert(#calls == 2 and vim.deep_equal(calls[2].languages, { "test_parser_b" }))
  calls[2].finish()
  calls[1].finish()
  assert(vim.wait(1000, function() return results[1] and results[2] ~= nil end))
  assert(#results[1] == 1 and #results[2] == 2)
end

return function()
  check_servers()
  check_filetypes()
  check_parsers()
end
