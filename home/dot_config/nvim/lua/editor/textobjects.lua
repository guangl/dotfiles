-- 根据可用的语法解析器安装文本对象。映射和捕获名在这里关联，SQL 捕获规则放在 queries/sql。
local api = vim.api
local filetype = require("language.tools.filetype")
local maps = {}
local M = {}

local function bind(modes, lhs, capture, action, desc)
  local function apply() action("@" .. capture) end
  for _, mode in ipairs(modes) do
    maps[#maps + 1] = { mode = mode, lhs = lhs, capture = capture, apply = apply, desc = desc }
  end
end

local select = require("nvim-treesitter-textobjects.select").select_textobject
local move = require("nvim-treesitter-textobjects.move")
local swap = require("nvim-treesitter-textobjects.swap")
for _, object in ipairs({
  { "f", "function", "函数", "outer" },
  { "a", "parameter", "参数", "inner" },
  { "k", "block", "代码块", "outer" },
  { "c", "class", "类" },
  { "?", "conditional", "条件" },
  { "o", "loop", "循环" },
}) do
  local key, name, label, target = unpack(object)
  bind({ "x", "o" }, "a" .. key, name .. ".outer", select, "整个" .. label)
  bind({ "x", "o" }, "i" .. key, name .. ".inner", select, label .. "内部")
  if target then
    local modes, upper, capture = { "n", "x", "o" }, key:upper(), name .. "." .. target
    bind(modes, "[" .. key, capture, move.goto_previous_start, "上一" .. label .. "起点")
    bind(modes, "]" .. key, capture, move.goto_next_start, "下一" .. label .. "起点")
    bind(modes, "[" .. upper, capture, move.goto_previous_end, "上一" .. label .. "终点")
    bind(modes, "]" .. upper, capture, move.goto_next_end, "下一" .. label .. "终点")
    bind({ "n" }, "<" .. upper, capture, swap.swap_previous, "与上一个" .. label .. "交换")
    bind({ "n" }, ">" .. upper, capture, swap.swap_next, "与下一个" .. label .. "交换")
  end
end

local function refresh()
  local ft = filetype.current(0)
  local lang = ft and ft ~= "log" and vim.treesitter.language.get_lang(ft) or nil
  if lang == vim.b.textobjects_lang then return end
  local captures = {}
  if lang then
    local ok, query = pcall(vim.treesitter.query.get, lang, "textobjects")
    if ok and query then
      for _, capture in ipairs(query.captures) do captures[capture] = true end
    else
      lang = nil
    end
  end
  if not lang and not vim.b.textobjects_lang then return end

  -- 仅接管当前语法支持的操作。切换类型时，保留其他插件的局部映射。
  for _, map in ipairs(maps) do
    local current = vim.fn.maparg(map.lhs, map.mode, false, true)
    if captures[map.capture] then
      if current.buffer ~= 1 then
        vim.keymap.set(map.mode, map.lhs, map.apply, { buffer = 0, silent = true, desc = map.desc })
      end
    elseif current.buffer == 1 and current.callback == map.apply then
      vim.keymap.del(map.mode, map.lhs, { buffer = 0 })
    end
  end
  vim.b.textobjects_lang = lang
end

-- 只撤销本模块注册的映射，其他插件后来接管的按键保持原样。
function M.detach()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) and vim.b[buf].textobjects_lang then
      api.nvim_buf_call(buf, function()
        for _, map in ipairs(maps) do
          local current = vim.fn.maparg(map.lhs, map.mode, false, true)
          if current.buffer == 1 and current.callback == map.apply then
            vim.keymap.del(map.mode, map.lhs, { buffer = 0 })
          end
        end
        vim.b.textobjects_lang = nil
      end)
    end
  end
end

function M.refresh_buffers()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if filetype.current(buf) then api.nvim_buf_call(buf, refresh) end
  end
end

function M.setup()
  local group = api.nvim_create_augroup("EditorTextobjects", { clear = true })
  api.nvim_create_autocmd({ "FileType", "BufEnter" }, { group = group, callback = refresh })
  -- 首次异步安装解析器后，vim.treesitter.start 会重设当前缓冲区的 syntax。
  api.nvim_create_autocmd("OptionSet", { group = group, pattern = { "syntax", "buftype" }, callback = refresh })
end

return M
