-- 工作区选择和服务初始化共用同一规则。chezmoi 的源目录可位于任意检出或 worktree。
local config_dir = vim.fn.stdpath("config")
local real_dir = vim.uv.fs_realpath(config_dir)

local function is_config(dir)
  return dir and (dir == config_dir or dir == real_dir
    or (dir:match("/dot_config/nvim$") and vim.fn.filereadable(dir .. "/init.lua") == 1))
end

return "lua_ls", {
  root_dir = function(bufnr, on_dir)
    local file = vim.api.nvim_buf_get_name(bufnr)
    for dir in vim.fs.parents(file) do
      if is_config(dir) then return on_dir(dir) end
    end
    on_dir(vim.fs.root(bufnr, { ".luarc.json", ".luarc.jsonc", ".git" }) or vim.fs.dirname(file))
  end,

  on_init = function(client)
    if not is_config(client.config.root_dir) then return end
    local settings = client.config.settings
    settings.Lua = vim.tbl_deep_extend("force", settings.Lua or {}, {
      -- vim.fn 的短前缀候选可能超过 LuaLS 默认的 100 项，导致 sign_define 被截断。
      completion = { maxSuggestCount = 512 },
      runtime = { version = "LuaJIT", path = { "lua/?.lua", "lua/?/init.lua" } },
      workspace = {
        checkThirdParty = false,
        library = { vim.env.VIMRUNTIME },
        -- 测试替换了 vim.ui.input、vim.fn.setreg 等函数，不能作为真实 API 的定义。
        ignoreDir = { "tests" },
      },
    })
  end,
}, "lua-language-server"
