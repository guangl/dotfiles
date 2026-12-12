-- 按关键字或线程查找日志，用 Quickfix 汇总命中行。导出和上下文查看沿用对应的文件位置。
local function keyword(text)
  -- 搜索原文，同时避免 Snacks 把关键词中的「 -- 」解释成额外的 rg 参数。
  return vim.fn.escape(text, [=[\.^$|?*+()[]{}-]=])
end

local function thread(id)
  if not id:match("^%d+$") then return "" end
  return ([=[(?i)(?:\b(?:tid|thread(?:[_-]?id)?)|线程号?)\s*[:=#：-]?\s*%s\b|\[%s\]]=]):format(id, id)
end

local modes = {
  { name = "关键词", query = keyword },
  { name = "错误", pattern = "(?i)error|fatal|panic|exception|错误|异常|失败" },
  { name = "警告", pattern = "(?i)warn|警告|告警" },
  { name = "线程号", query = thread },
}

-- 搜索尚在返回结果时关闭选择器会截断列表。改了搜索内容或取消时放弃这次导出。
local function quickfix(picker)
  local filter = picker.input.filter
  local search, pattern = filter.search, filter.pattern
  local function export()
    if picker.closed or filter.search ~= search or filter.pattern ~= pattern then return end
    if picker:is_active() then
      vim.defer_fn(export, 50)
    else
      require("snacks.picker.actions").qflist(picker)
    end
  end
  export()
end

local function context()
  local file = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype == "" and (file:match("%.log$") or file:match("%.LOG$")
      or file:match("%.log%.%d+$") or file:match("%.trc$")) then
    local enc = vim.bo.fileencoding
    return vim.fs.dirname(file), enc == "gb18030" or enc == "cp936" or enc == "gbk"
  end
  return vim.fn.getcwd(), false
end

return function()
  local cwd, gb = context()
  local encodings = gb and { "gb18030", "utf-8" } or { "utf-8", "gb18030" }
  local choices = {}
  for _, enc in ipairs(encodings) do
    for _, mode in ipairs(modes) do
      local label = mode.name .. " · " .. (enc == "gb18030" and "GB18030 (GBK)" or "UTF-8")
      choices[#choices + 1] = { label = label, enc = enc, mode = mode }
    end
  end
  vim.ui.select(choices, {
    prompt = "搜索日志 " .. vim.fn.fnamemodify(cwd, ":~"),
    format_item = function(choice) return choice.label end,
  }, function(choice)
    if not choice then return end
    local mode = choice.mode
    require("snacks").picker.grep({
      title = "日志 · " .. choice.label,
      cwd = cwd,
      ignored = true,
      glob = { "*.log.[0-9]*", "!*.log.[0-9]*[!0-9]*", "*.log", "*.LOG", "*.trc" },
      args = { "--encoding", choice.enc },
      actions = { qflist = quickfix },
      -- 直接显示 rg 解码后的匹配行，选中打开前不预读原始文件。
      layout = { preview = false },
      live = mode.query ~= nil,
      supports_live = false,
      limit = 10000,
      limit_live = 10000,
      filter = {
        transform = function(_, filter)
          filter.search = mode.pattern or mode.query(filter.search)
        end,
      },
    })
  end)
end
