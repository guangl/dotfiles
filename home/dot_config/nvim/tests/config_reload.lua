-- 用独立目录模拟同一文件的保存、外部原子替换和错误恢复。
return function(dir)
  local base = dir .. "/hot"
  local api = vim.api
  local reload = require("config.reload")
  local source = vim.fn.stdpath("config") .. "/lua/database/completion.lua"
  local target = base .. "/lua/database/completion.lua"
  vim.fn.mkdir(vim.fs.dirname(target), "p")
  local original = require("database.completion")
  local notify, updates, failures = vim.notify, 0, 0
  local function write(lines)
    vim.fn.writefile(lines, target .. ".new")
    assert(vim.uv.fs_rename(target .. ".new", target))
  end
  local function run()
    local adapter = require("database.bound_query")
    local query_file = vim.fn.stdpath("config") .. "/lua/database/bound_query.lua"
    assert(type(dofile(query_file).send_catalog_connection) == "function")
    reload.apply("lua/database/bound_query.lua")
    assert(adapter == require("database.bound_query"))
    reload.setup(base)
    vim.notify = function(msg, level, opts)
      if msg == "已热加载 lua/database/completion.lua" then updates = updates + 1
      elseif opts and opts.title == "重载失败 · lua/database/completion.lua" then failures = failures + 1
      else notify(msg, level, opts) end
    end
    local load = "local mod = dofile(" .. string.format("%q", source) .. ")"
    write({ load, "mod.probe = 1", "return mod" })
    local function saved()
      api.nvim_exec_autocmds("BufWritePost", { group = "ReloadNvimConfig", pattern = target })
    end
    saved()
    saved()
    assert(updates == 1 and require("database.completion").probe == 1)
    write({ load, "mod.setup = function() error('invalid') end", "return mod" })
    saved()
    assert(failures == 1 and require("database.completion").probe == 1)
    write({ load, "mod.probe = 2", "return mod" })
    assert(vim.wait(3000, function() return updates == 2 end), "外部写入未触发重载")
    assert(require("database.completion").probe == 2)
    assert(#api.nvim_get_autocmds({ group = "GripCompletion" }) == 4)
  end
  local ok, err = xpcall(run, debug.traceback)
  vim.notify = notify
  reload.setup()
  package.loaded["database.completion"] = original
  original.setup()
  assert(ok, err)
end
