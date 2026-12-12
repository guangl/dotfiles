-- 只更新插件自己的选项，不重新运行 lazy.setup，也不卸载有活动会话的插件。
local M = {}

-- Snacks 2.x 以缩进宽度为键缓存虚拟文本，disable/enable 不会清空字符缓存。
-- 复用原来的监听器和计时器，避免每次保存都重新创建整个模块。
local function upvalue(fn, key)
  if type(fn) ~= "function" then return end
  for n = 1, math.huge do
    local name, value = debug.getupvalue(fn, n)
    if not name or name == key then return value end
  end
end

local function indent(opts)
  local guides = Snacks.indent
  local marks = upvalue(upvalue(guides.on_win, "get_extmarks"), "cache_extmarks")
  local old, enabled = Snacks.config.indent, guides.enabled
  local function set(value, enable)
    guides.disable()
    if marks then for key in pairs(marks) do marks[key] = nil end end
    Snacks.config.indent = value
    if enable then guides.enable() end
    vim.cmd("redraw!")
  end
  local ok, err = pcall(set, opts or {}, opts and opts.enabled ~= false)
  if not ok then
    pcall(set, old, enabled)
    error(err)
  end
end

local function snacks(spec)
  local opts = spec.opts
  for _, key in ipairs({ "indent", "picker", "dashboard", "image", "bigfile", "styles" }) do
    assert(opts[key] == nil or type(opts[key]) == "table", "Snacks 配置无效：" .. key)
  end
  -- 先检查嵌套项，避免出错后每次重绘都失败。
  local cfg = opts.indent or {}
  for _, key in ipairs({ "indent", "scope", "chunk", "animate" }) do
    local item = cfg[key]
    assert(item == nil or type(item) == "table", "缩进配置无效：" .. key)
    if item and item.char ~= nil then
      assert(type(item.char) == (key == "chunk" and "table" or "string"), "缩进字符无效：" .. key)
    end
  end
  indent(opts.indent)
  for _, key in ipairs({ "picker", "dashboard", "image", "bigfile" }) do
    Snacks.config[key] = opts[key] or {}
  end
  for name, style in pairs(opts.styles or {}) do Snacks.config.style(name, style) end
end

function M.dashboard(file)
  local opts = dofile(file)
  assert(type(opts) == "table", "启动页配置无效")
  package.loaded["ui.dashboard"] = opts
  Snacks.config.dashboard = opts
end

-- Noice 的自动签名提示单独管理事件。不要重新挂载整个消息界面。
local function noice(spec)
  local cfg = require("noice.config")
  local opts = vim.deepcopy(spec.opts)
  cfg.fix_legacy(opts)
  local signature = vim.tbl_deep_extend("force", cfg.defaults().lsp.signature, opts.lsp.signature or {})
  assert(type(signature.auto_open) == "table", "自动参数提示配置无效")
  if not cfg.options.lsp then return end
  cfg.options.lsp.signature = signature
  vim.api.nvim_create_augroup("noice_lsp_signature", { clear = true })
  if signature.enabled then require("noice.lsp.signature").setup() end
end

local function rust(spec)
  local key = "rustaceanvim.config.internal"
  local old, prev = package.loaded[key], vim.g.rustaceanvim
  local ok, fresh = pcall(function()
    spec.init()
    if not old then return end
    package.loaded[key] = nil
    local config = require(key)
    local valid, err = require("rustaceanvim.config.check").validate(config)
    assert(valid, err)
    return config
  end)
  package.loaded[key] = old
  if not ok then vim.g.rustaceanvim = prev; error(fresh) end
  if not old then return end
  -- 已加载的命令持有原表，保留引用并按工作区推送新设置。
  for k in pairs(old) do old[k] = nil end
  for k, v in pairs(fresh) do old[k] = v end
  for _, client in ipairs(vim.lsp.get_clients({ name = "rust-analyzer" })) do
    local buf = next(client.attached_buffers)
    if buf then require("rustaceanvim.lsp").reload_settings(buf) end
  end
end

local function dap(spec)
  assert(not next(require("dap").sessions()), "请在调试结束后再次保存，避免重建活动调试面板")
  spec.config()
end

local live = {
  ["snacks.nvim"] = snacks,
  ["noice.nvim"] = noice,
  rustaceanvim = rust,
  ["nvim-dap"] = dap,
  ["nvim-treesitter-context"] = function(spec) require("treesitter-context").setup(spec.opts) end,
  ["nvim-treesitter-textobjects"] = function(spec) spec.config(nil, spec.opts) end,
  ["flash.nvim"] = function(spec) require("flash").setup(spec.opts) end,
}

function M.apply(file)
  local spec = dofile(file)
  assert(type(spec) == "table" and type(spec[1]) == "string", "插件声明无效")
  local name = spec.name or vim.fs.basename(spec[1])
  local plugin = require("lazy.core.config").plugins[name]
  assert(plugin, "新增插件需要重启：" .. name)
  local loaded = plugin._.loaded or name == "rustaceanvim"
  if loaded then
    local apply = assert(live[name], "该插件已加载，修改需重启：" .. name)
    apply(spec)
  elseif spec.init then
    error("修改初始化钩子需要重启：" .. name)
  end
  -- 尚未加载的插件沿用原触发条件，首次使用时读取新选项。
  plugin.opts, plugin.config, plugin._.cache = spec.opts, spec.config, nil
  if not loaded then return "首次使用时生效" end
  if name == "noice.nvim" then return "仅更新参数提示" end
  if name == "snacks.nvim" then return "缩进已刷新，选择器和主页下次打开生效" end
end

return M
