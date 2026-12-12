-- 仅在编辑这份配置时加入 Neovim 运行库和 LuaJIT 设置，避免影响普通 Lua 项目的诊断环境。
local config_dir = vim.fn.stdpath("config")

return "lua_ls", {
  -- 仅对自己的 Neovim 配置固定工作区；普通 Lua 项目遵循项目标记。
  root_dir = function(bufnr, on_dir)
    local path = vim.api.nvim_buf_get_name(bufnr)
    if vim.fs.relpath(config_dir, path) then
      on_dir(config_dir)
    else
      on_dir(vim.fs.root(bufnr, { ".luarc.json", ".luarc.jsonc", ".git" }) or vim.fs.dirname(path))
    end
  end,
  on_init = function(client)
    if client.config.root_dir == config_dir then
      client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua or {}, {
        runtime = { version = "LuaJIT" },
        workspace = {
          library = { vim.env.VIMRUNTIME },
          ignoreDir = { "tests" }
        },
      })
    end
  end,
}, "lua-language-server"
