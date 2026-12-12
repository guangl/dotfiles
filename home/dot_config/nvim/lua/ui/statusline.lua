-- 由事件更新文件大小、诊断和语言服务状态，绘制时按窗口宽度选择需要展示的信息。
local M = {}
local api, fn = vim.api, vim.fn

local modes = {
  n = { "普通", "Normal" }, i = { "插入", "Insert" }, R = { "替换", "Replace" },
  v = { "可视", "Visual" }, V = { "行选", "Visual" }, ["\22"] = { "块选", "Visual" },
  s = { "选择", "Visual" }, S = { "行选", "Visual" }, ["\19"] = { "块选", "Visual" },
  c = { "命令", "Command" }, t = { "终端", "Terminal" }, r = { "提示", "Command" },
}

local function colors()
  local function hl(name) return api.nvim_get_hl(0, { name = name, link = false }) end
  local base, panel = hl("Normal"), hl("NormalFloat")
  local bg, fg = base.bg or 0x222436, base.fg or 0xc8d3f5
  local blue = hl("Function").fg or 0x82aaff
  local green = hl("String").fg or 0xc3e88d
  local red, amber = hl("DiagnosticError").fg or 0xff757f, hl("DiagnosticWarn").fg or 0xffc777
  local cyan, purple = hl("DiagnosticInfo").fg or 0x86e1fc, hl("Statement").fg or 0xc099ff
  local muted = hl("StatusLine").fg or 0x929abb
  local function define(name, color, background, bold)
    api.nvim_set_hl(0, "EditorStatus" .. name, { fg = color, bg = background or panel.bg or bg, bold = bold })
  end
  for name, color in pairs({
    Normal = blue, Insert = green, Replace = red, Visual = purple, Command = amber, Terminal = cyan,
  }) do
    define(name, bg, color, true)
    define(name .. "Progress", color, nil, true)
  end
  define("File", fg, nil, true)
  define("Text", muted)
  define("Divider", hl("Comment").fg or muted)
  define("Position", fg)
  define("Branch", purple)
  define("Add", green)
  define("Change", blue)
  define("Delete", red)
  define("Warn", amber)
  define("Error", red)
  define("Info", cyan)
  define("Hint", purple)
end

-- 按文件事件更新磁盘大小，避免重绘时访问磁盘。GBK、CRLF 的字节数以实际文件为准。
local function update_size(ev)
  local buf = ev.buf
  if vim.bo[buf].buftype ~= "" then return end
  local path = api.nvim_buf_get_name(buf)
  local stat = path ~= "" and not path:match("^%w+://") and vim.uv.fs_stat(path)
  local label
  if stat and stat.type == "file" then
    local size = stat.size
    label = size .. " B"
    for _, unit in ipairs({ "KiB", "MiB", "GiB", "TiB" }) do
      if size < 1024 then break end
      size = size / 1024
      label = ("%.1f %s"):format(size, unit)
    end
  end
  vim.b[buf].editor_status_size = label
end

local function update_lsp(ev)
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf })) do
    -- LspDetach 在客户端实际移除前触发。
    if ev.event ~= "LspDetach" or client.id ~= ev.data.client_id then names[#names + 1] = client.name end
  end
  table.sort(names)
  vim.b[ev.buf].editor_status_lsp = #names > 0 and ("LSP " .. table.concat(names, ", ")) or nil
  vim.cmd.redrawstatus()
end

local function update_diagnostics(ev)
  local c = vim.diagnostic.count(ev.buf)
  vim.b[ev.buf].editor_status_counts = { c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 0 }
  vim.cmd.redrawstatus()
end

local titles = {
  snacks_dashboard = "主页", snacks_picker_input = "搜索", snacks_picker_list = "搜索结果",
  grip_schema = "Grip 表结构", grip_er = "Grip 关系图", ["grip-welcome"] = "Grip",
  lazy = "插件管理", mason = "语言工具", qf = "Quickfix", help = "帮助",
}

local function filename(buf, bo)
  local path = api.nvim_buf_get_name(buf)
  if bo.buftype == "terminal" then
    local task = vim.b[buf].run_project_task
    if task == "flamegraph" then return "Rust 火焰图" end
    return task == "test" and "项目测试" or task == "run" and "项目运行" or "Shell"
  end
  if vim.b[buf].duckdb_title then return vim.b[buf].duckdb_title end
  if path == "grip://query" then return "Grip 查询" end
  if path:match("^grip://") then return titles[bo.filetype] or "Grip 结果" end
  if titles[bo.filetype] then return titles[bo.filetype] end
  if bo.buftype == "nofile" then return "临时输出" end
  return path:match("[^/]+$") or vim.b[buf].sql_tab_name or "未命名"
end

-- 保留末尾的文件名和扩展名，以显示宽度为准，不切断中文字符。
-- 在有限的显示宽度内安排字段，终端列宽与 UTF-8 字节数可能不同。
local function fit(text, width)
  text = fn.strtrans(text)
  if fn.strdisplaywidth(text) <= width then return text end
  if width < 2 then return "…" end
  local n = fn.strchars(text, true)
  for i = math.max(0, n - width + 1), n do
    local tail = fn.strcharpart(text, i, n, true)
    if fn.strdisplaywidth(tail) < width then return "…" .. tail end
  end
end

local formats = { unix = "LF", dos = "CRLF", mac = "CR" }
local severities = { "Error", "Warn", "Info", "Hint" }

function M.render(width)
  width = width or vim.o.columns
  local win = vim.g.statusline_winid or 0
  local buf = api.nvim_win_get_buf(win)
  local bo, b = vim.bo[buf], vim.b[buf]
  local mode = modes[api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  local cursor, total = api.nvim_win_get_cursor(win), api.nvim_buf_line_count(buf)
  local left = width
  -- 先给关键字段留位置，最后按阅读顺序拼接。外部文本必须转义状态栏的 % 指令。
  local function part(group, text)
    if not text or text == "" then return "" end
    text = fn.strtrans(text)
    local length = fn.strdisplaywidth(text) + 2
    if length > left then return "" end
    left = left - length
    return "%#EditorStatus" .. group .. "# " .. text:gsub("%%", "%%%%") .. " "
  end
  local badge = part(mode[2], mode[1])
  local position = part("Position", ("%d/%d:%d"):format(cursor[1], total, cursor[2] + 1))
  local file = bo.buftype == ""
  local changed = (file or bo.buftype == "acwrite") and bo.modified and "●" or ""
  local readonly = file and (bo.readonly or not bo.modifiable)
  if readonly then changed = changed == "" and "只读" or "● 只读" end
  local flags = part("Warn", changed)
  local name = part("File", fit(filename(buf, bo), math.min(math.floor(width / 3), left - 2)))
  local fill = "%#EditorStatusText#%="
  if not file then return badge .. name .. flags .. fill .. position end

  local enc = bo.fileencoding ~= "" and bo.fileencoding:upper() or "UTF-8"
  local encoding = part(enc == "UTF-8" and "Text" or "Info", enc == "CP936" and "GBK" or enc)
  local size = part("Text", b.editor_status_size)
  local diagnostics = {}
  for i, count in ipairs(b.editor_status_counts or {}) do
    if count > 0 then
      local severity = severities[i]
      local label = part(severity, severity:sub(1, 1) .. count)
      if label == "" then break end
      diagnostics[#diagnostics + 1] = label
    end
  end
  local percent = part(mode[2] .. "Progress", ("%3d%%"):format(math.floor(cursor[1] * 100 / total)))
  -- 左右两组之间留出呼吸空间。
  if left >= 4 then left = left - 2 end
  local git = b.gitsigns_status_dict or {}
  local branch = git.head and git.head ~= "" and part("Branch", "Git " .. fit(git.head, 22)) or ""
  local ft = bo.filetype
  if bo.syntax == "local_log" then ft = ft == "bigfile" and "大日志" or "日志" end
  local kind = part("Info", ft ~= "" and ft or "text")
  local eol = part("Text", formats[bo.fileformat])
  -- 一起显示或隐藏三类变更，避免空间不足时把缺失的一项误读为 0。
  local changes, before = "", left
  if branch ~= "" then
    for _, item in ipairs({ { "Add", "+", git.added }, { "Change", "~", git.changed }, { "Delete", "-", git.removed } }) do
      if item[3] and item[3] > 0 then
        local label = part(item[1], item[2] .. item[3])
        if label == "" then changes, left = "", before; break end
        changes = changes .. label
      end
    end
  end
  local lsp = part("Text", b.editor_status_lsp)
  -- 只用剩余空间分组，窄窗口优先保留内容。
  local metadata = kind .. encoding .. eol .. size
  local divider = metadata ~= "" and position ~= "" and part("Divider", "│") or ""
  local git_gap = branch ~= "" and name ~= "" and part("Divider", "·") or ""
  return badge .. name .. flags .. git_gap .. branch .. changes .. fill
    .. table.concat(diagnostics) .. lsp .. metadata .. divider .. position .. percent
end

function M.setup()
  colors()
  local group = api.nvim_create_augroup("EditorStatus", { clear = true })
  local function on(events, callback)
    api.nvim_create_autocmd(events, { group = group, callback = callback })
  end
  on("ColorScheme", colors)
  on({ "BufReadPost", "BufWritePost", "BufFilePost", "FileChangedShellPost" }, update_size)
  -- 恢复分屏期间 resession 会屏蔽 BufReadPost，补齐非活动窗口的大小。
  api.nvim_create_autocmd("User", {
    group = group, pattern = "ResessionLoadPost",
    callback = function()
      for _, win in ipairs(api.nvim_list_wins()) do update_size({ buf = api.nvim_win_get_buf(win) }) end
      vim.cmd.redrawstatus()
    end,
  })
  on({ "LspAttach", "LspDetach" }, update_lsp)
  on("DiagnosticChanged", update_diagnostics)
  on("ModeChanged", function() vim.cmd.redrawstatus() end)
  api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", command = "redrawstatus" })
  vim.o.showmode = false
  vim.o.laststatus = 3
  vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"
end

return M
