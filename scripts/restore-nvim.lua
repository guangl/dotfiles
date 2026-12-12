-- The installer queues asynchronous Mason and Tree-sitter jobs.
-- Keep the headless process alive until the configured tools are usable.
local function ready()
  local servers = require("language.tools.servers")
  servers.setup()
  for _, entry in ipairs(servers.list) do
    if vim.fn.executable(servers.executable(entry) or entry.package) == 0 then return false end
  end
  return #require("language.tools.treesitter").missing(servers.explicit) == 0
end

local ok, err = pcall(function()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  vim.cmd.NvimInstall()
  assert(vim.wait(600000, ready, 1000), "Run :NvimInstall and inspect :MasonLog")
end)
if not ok then
  print(err)
  vim.cmd.cquit(1)
end
