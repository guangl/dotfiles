-- 在打开文件时检查语言解析器，安装完成后重新确认目标缓冲区仍可使用对应的语法高亮。
local filetype = require("language.tools.filetype")
local has_parser = require("language.tools.highlight")
local M = {}

local function supported(lang)
  return lang and require("nvim-treesitter.parsers")[lang] ~= nil
end

function M.missing(filetypes)
  local wanted = { json = true }
  for ft in pairs(filetypes) do
    local lang = vim.treesitter.language.get_lang(ft)
    if lang then wanted[lang] = true end
  end
  local missing = {}
  for lang in pairs(wanted) do
    if supported(lang) and not has_parser(lang) then table.insert(missing, lang) end
  end
  table.sort(missing)
  return missing
end

-- 手动批量安装和打开文件走同一个队列。每种语言只启动一次安装。
local pending = {}
function M.install(languages, done)
  if #languages == 0 then return done({}) end
  local remaining, failed = #languages, {}
  local function settled(lang, ready)
    if not ready then table.insert(failed, lang) end
    remaining = remaining - 1
    if remaining == 0 then done(failed) end
  end

  local fresh = {}
  for _, lang in ipairs(languages) do
    if not pending[lang] then
      pending[lang] = {}
      table.insert(fresh, lang)
    end
    table.insert(pending[lang], settled)
  end
  if #fresh == 0 then return end

  local function complete()
    -- 刷新运行时查询缓存，并逐项验证，批量安装可能部分成功。
    vim.o.runtimepath = vim.o.runtimepath
    for _, lang in ipairs(fresh) do
      local callbacks = pending[lang]
      pending[lang] = nil
      local ready = has_parser(lang)
      for _, callback in ipairs(callbacks) do callback(lang, ready) end
    end
  end
  local ok, err = pcall(function()
    require("nvim-treesitter").install(fresh):await(vim.schedule_wrap(complete))
  end)
  if not ok then
    complete()
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end

local waiting = {}
local function on_open(buf, ft)
  local lang = vim.treesitter.language.get_lang(ft)
  if not lang then return end
  if has_parser(lang) and pcall(vim.treesitter.start, buf, lang) then return end
  if not supported(lang) or waiting[buf] == lang then return end
  waiting[buf] = lang
  M.install({ lang }, function(failed)
    if waiting[buf] ~= lang then return end
    waiting[buf] = nil
    local current = filetype.current(buf)
    if not current or vim.treesitter.language.get_lang(current) ~= lang then return end
    if #failed > 0 or not pcall(vim.treesitter.start, buf, lang) then
      vim.notify("无法启用 " .. lang .. " 语法高亮，请查看 :messages", vim.log.levels.WARN)
    end
  end)
end

function M.setup(opts)
  vim.fn.mkdir(opts.install_dir, "p")
  require("nvim-treesitter").setup(opts)
  vim.treesitter.language.register("xml", "xsl")
  vim.treesitter.language.register("sql", "mysql")
  filetype.on_open("TreesitterOnFileType", on_open)
end

return M
