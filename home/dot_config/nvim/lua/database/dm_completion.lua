-- 按 Grip 当前连接管理达梦客户端。只跟踪本模块启动的实例，切换连接时不干预用户单独启动的服务。
-- Grip only starts the dedicated server when a Dameng connection is selected.
-- Never send credentials to LSP logs or attach a catalog to a different connection.
local M = {}
-- 保留本模块启动的客户端编号，独立会话仍由用户管理。
local previous = package.loaded["database.dm_completion"]
local attached = type(previous) == "table" and previous.attached or {}
M.attached = attached

local function current()
  if not vim.tbl_contains({ "sql", "plsql" }, vim.bo.filetype) then
    return
  end
  local db = require("dadbod-grip.db")
  local url = db.resolved_url(db.get_url())
  if require("database.placeholders").kind(url) == "dameng" then
    return url
  end
end

-- 如果环境变量已指定目标库，先核对账号、地址和端口，防止把该库的目录挂到另一连接。
local function sync()
  local buf, url = vim.api.nvim_get_current_buf(), current()
  local target
  if vim.env.DM_LSP_HOST then
    target = ("dameng://%s@%s:%s"):format(
      vim.env.DM_LSP_USER or "",
      vim.env.DM_LSP_HOST,
      vim.env.DM_LSP_PORT or "5236"
    )
  end
  local id = attached[buf]
  if id and (not url or (target and url ~= target)) then
    attached[buf] = nil
    if vim.lsp.buf_is_attached(buf, id) then
      vim.lsp.buf_detach_client(buf, id)
    end
  end
  if not url then
    return
  end
  -- Explicit standalone sessions manage their own server.
  if #vim.lsp.get_clients({ name = "dm_lsp", bufnr = buf }) > 0 then
    return
  end
  local bin = vim.fn.expand("~/.local/bin/dm-lsp")
  if vim.fn.executable(bin) ~= 1 then
    return
  end
  if target and url ~= target then
    return
  end
  attached[buf] = vim.lsp.start({ name = "dm_lsp", cmd = { bin }, root_dir = vim.fn.getcwd() })
end

-- 进入各缓冲区的上下文再取连接，使局部 db 设置优先于全局默认连接。
function M.refresh_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and (attached[buf] or vim.tbl_contains({ "sql", "plsql" }, vim.bo[buf].filetype)) then
      vim.api.nvim_buf_call(buf, sync)
    end
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("GripDamengCompletion", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "InsertEnter", "FileType" }, {
    group = group,
    callback = function(ev)
      if attached[ev.buf] or vim.tbl_contains({ "sql", "plsql" }, vim.bo[ev.buf].filetype) then
        sync()
      end
    end,
  })
  -- 销毁缓冲区后清掉编号，避免保留已失效的客户端关联。
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(ev)
      attached[ev.buf] = nil
    end,
  })
end
return M
