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

-- 在同一 Git 仓库中区分源配置、真实配置和普通 Lua 项目。
local function check_lua_workspace(dir)
  local cfg = vim.lsp.config.lua_ls
  local source = dir .. "/home/dot_config/nvim"
  local project = dir .. "/example"
  vim.fn.mkdir(dir .. "/.git", "p")
  vim.fn.mkdir(source .. "/lua/ui/plugins", "p")
  vim.fn.writefile({}, source .. "/init.lua")
  vim.fn.mkdir(project, "p")
  vim.fn.writefile({ "{}" }, project .. "/.luarc.jsonc")
  local function resolve(file, expected)
    local buf = api.nvim_create_buf(false, false)
    api.nvim_buf_set_name(buf, file)
    local root
    cfg.root_dir(buf, function(path) root = path end)
    api.nvim_buf_delete(buf, { force = true })
    assert(root == expected, tostring(root))
    local settings = { Lua = { hint = { enable = true } } }
    cfg.on_init({ config = { root_dir = root, settings = settings } })
    assert(settings.Lua.hint.enable)
    return settings.Lua
  end
  for _, path in ipairs({ vim.fn.stdpath("config"), source }) do
    local lua = resolve(path .. "/lua/ui/plugins/example.lua", path)
    assert(lua.runtime.version == "LuaJIT")
    assert(lua.completion.maxSuggestCount == 512)
    assert(vim.tbl_contains(lua.workspace.library, vim.env.VIMRUNTIME))
    assert(vim.tbl_contains(lua.workspace.ignoreDir, "tests"))
    assert(not lua.diagnostics)
  end
  assert(not resolve(project .. "/example.lua", project).workspace)
  assert(not resolve(dir .. "/home/dot_config/nvim-other.lua", dir).runtime)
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

return function(dir)
  check_servers()
  check_lua_workspace(dir .. "/lua-workspace")
  check_filetypes()
  check_parsers()
end
