-- 建立文件类型到语言服务的映射。区分服务名、启动命令和 Mason 包名，三者不一定相同。
local M = { explicit = {}, configured = {}, list = {} }

-- 语言文件只声明对 nvim-lspconfig 的覆盖，合并后再建立文件类型索引。
function M.setup()
  if #M.list > 0 then return end
  local dir = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "language")
  for _, file in ipairs(vim.fn.globpath(dir, "*.lua", false, true)) do
    local name, overrides, package_name = dofile(file)
    vim.lsp.config(name, overrides)
    M.configured[name] = true
    local entry = { name = name, package = package_name }
    table.insert(M.list, entry)
    for _, ft in ipairs(vim.lsp.config[name].filetypes or {}) do
      M.explicit[ft] = entry
    end
  end
end

function M.executable(entry)
  local cmd = vim.lsp.config[entry.name].cmd
  if type(cmd) == "table" then return cmd[1] end
  if type(cmd) ~= "function" then return end
  -- 保留 lspconfig 选择项目内版本的函数。显式配置的这两个服务与包同名。
  if entry.name == "ts_ls" or entry.name == "yamlls" then return entry.package end
  -- 通用服务的包名可能与命令不同，例如 json-lsp 提供 vscode-json-language-server。
  if entry.bin and vim.tbl_count(entry.bin) == 1 then return (next(entry.bin)) end
end

local preferred = {
  json = "jsonls", jsonc = "jsonls",
  html = "html", css = "cssls", scss = "cssls", less = "cssls",
  sh = "bashls", bash = "bashls",
  c = "clangd", cpp = "clangd",
  markdown = "marksman", go = "gopls",
}

-- 首选指定服务器，其次选择覆盖类型较少的服务器，同分按名称稳定排序。
local function consider(result, name, spec, filetypes)
  for _, ft in ipairs(filetypes) do
    local rank = preferred[ft] == name and 0 or #filetypes
    local old = result[ft]
    if not M.explicit[ft] and (not old or rank < old.rank or (rank == old.rank and name < old.name)) then
      result[ft] = { name = name, package = spec.name, bin = spec.bin, rank = rank }
    end
  end
end

function M.build_catalog(specs)
  local result = {}
  for _, spec in ipairs(specs or require("mason-registry").get_all_package_specs()) do
    local name = vim.tbl_get(spec, "neovim", "lspconfig")
    if name and not M.configured[name] then
      local ok, cfg = pcall(function() return vim.lsp.config[name] end)
      if ok and cfg and cfg.filetypes then consider(result, name, spec, cfg.filetypes) end
    end
  end
  return result
end

return M
