-- 用独立文件触发保存，检查切换、回滚和重复保存，不修改实际配置。
return function(dir)
  local api, reload = vim.api, require("config.reload")
  local base = dir .. "/reload-extra"
  local root = vim.fn.stdpath("config")
  local notify, failures = vim.notify, 0
  local function save(path, lines)
    local target = base .. "/lua/" .. path .. ".lua"
    vim.fn.mkdir(vim.fs.dirname(target), "p")
    vim.fn.writefile(lines, target)
    api.nvim_exec_autocmds("BufWritePost", { group = "ReloadNvimConfig", pattern = target })
  end
  local function source(path)
    return ("local spec = dofile(%q)"):format(root .. "/lua/" .. path .. ".lua")
  end

  local function check()
    vim.fn.mkdir(base, "p")
    reload.setup(base)
    vim.notify = function(_, level)
      if level == vim.log.levels.ERROR then failures = failures + 1 end
    end
    local snacks = "ui/plugins/snacks"
    for _, char in ipairs({ "│", "┊", "│" }) do
      save(snacks, { source(snacks), ('spec.opts.indent.indent.char = "%s"'):format(char), "return spec" })
      assert(Snacks.indent.enabled and Snacks.config.indent.indent.char == char)
      assert(#api.nvim_get_autocmds({ group = "snacks_indent" }) == 4)
    end
    save(snacks, { source(snacks), "spec.opts.indent.scope = 42", "return spec" })
    assert(failures == 1 and Snacks.indent.enabled and Snacks.config.indent.indent.char == "│")
    save(snacks, { source(snacks), "spec.opts.indent.enabled = false", "return spec" })
    assert(not Snacks.indent.enabled)
    reload.apply("lua/ui/plugins/snacks.lua")
    assert(Snacks.indent.enabled)

    local command = require("project.command")
    save("project/command", { source("project/command"), 'spec.root = function() return "probe" end', "return spec" })
    assert(command.root() == "probe" and command == require("project.command"))
    save("project/command", { "return {}" })
    assert(failures == 2 and command.root() == "probe")
    reload.apply("lua/project/command.lua")

    local servers = require("language.tools.servers")
    local was_enabled = vim.lsp.is_enabled("pylsp")
    save("language/python", { 'return "pylsp", { filetypes = {"python", "probe"}, settings = { test = true } }, "python-lsp-server"' })
    assert(servers.explicit.probe == servers.explicit.python and vim.lsp.config.pylsp.settings.test)
    save("language/python", { 'return "pylsp", { filetypes = {"lua"} }, "python-lsp-server"' })
    assert(failures == 3 and vim.lsp.config.pylsp.settings.test and servers.explicit.lua.name == "lua_ls")
    reload.apply("lua/language/python.lua")
    assert(not servers.explicit.probe and not vim.lsp.config.pylsp.settings.test)
    assert(vim.lsp.is_enabled("pylsp") == was_enabled)
    local rust = require("rustaceanvim.config.internal")
    reload.apply("lua/language/plugins/rustaceanvim.lua")
    assert(rust == require("rustaceanvim.config.internal"))
    assert(rust.server.default_settings["rust-analyzer"].check.command == "clippy")
    local flash = require("lazy.core.config").plugins["flash.nvim"]
    local loaded = flash._.loaded
    reload.apply("lua/editor/plugins/flash.lua")
    assert(flash._.loaded == loaded)
    assert(failures == 3)
    local plugin = require("lazy.core.config").plugins["nvim-dap"]
    if plugin then
      local dap = require("dap")
      local sessions = dap.sessions
      dap.sessions = function() return { true } end
      local path = "language/plugins/dap"
      local lines = { source(path), "return spec" }
      save(path, lines)
      dap.sessions = sessions
      assert(failures == 4)
      save(path, lines)
      assert(failures == 4 and #api.nvim_get_autocmds({ group = "DapuiWindowsSetup" }) == 2)
    end
  end

  local ok, err = xpcall(check, debug.traceback)
  vim.notify = notify
  reload.setup()
  assert(ok, err)
end
