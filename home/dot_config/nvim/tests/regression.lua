-- 按固定顺序运行各测试模块。用受保护调用捕获失败，清理临时目录后再报告原始错误。
-- 每个测试模块返回一个函数，接收本次运行专用的临时目录。
local suites = {
  "runtime", "config_reload", "reload_extra", "debugging", "keymaps", "language", "navigation", "session", "encoding", "sql", "editor", "edit_safety", "completion",
  "plugins", "log_search", "sql_snippets", "project_test",
  "textobjects", "statusline",
}
local root = vim.fs.joinpath(vim.fn.stdpath("config"), "tests")

local function run(dir)
  local counts = {}
  for _, name in ipairs(suites) do
    local test = dofile(vim.fs.joinpath(root, name .. ".lua"))
    counts[name] = test(dir)
  end
  return counts
end

local base = vim.fn.expand("~/.codex/task-archives/projects")
vim.fn.mkdir(base, "p")
local dir = assert(vim.uv.fs_mkdtemp(base .. "/nvim-test-XXXXXX"))
local ok, result = xpcall(function() return run(dir) end, debug.traceback)
vim.fn.delete(dir, "rf")
assert(ok, result)
return result
