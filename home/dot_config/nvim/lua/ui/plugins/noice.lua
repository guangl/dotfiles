-- 管理命令行、消息与语言服务浮窗。常见报错按原始文本匹配中文提示，新增翻译时保留错误编号。
-- 仅在浮窗中精简文案，消息历史保留原文。
local translations = {
  ["E32: No file name"] = "尚未指定文件名",
  ["E37: No write since last change"] = "当前文件有未保存的修改",
  ['E162: No write since last change for buffer "[No Name]"'] = "未命名缓冲区有未保存的修改",
  ["W10: Warning: Changing a readonly file"] = "正在修改只读文件",
}

local styles = {
  error = { "", "错误", "DiagnosticError" },
  warn = { "", "警告", "DiagnosticWarn" },
  info = { "", "提示", "DiagnosticInfo" },
  debug = { "", "调试", "DiagnosticHint" },
  trace = { "", "跟踪", "Comment" },
}

local function notice(out, _, msg)
  local style = styles[msg.level]
  -- 进度条和普通命令回显保留原有高亮。
  if not style then
    out:append(" ")
    out:append(msg)
    return
  end

  local icon, label, hl = unpack(style)
  local title = msg.opts.title
  local text = msg:content()
  local code, body = text:match("^([EW]%d+): +(.+)$")
  local status = title == "Snacks" and text:match("^Terminal exited with code (%d+)%.")
  if status == "130" then
    icon, label, hl = unpack(styles.info)
    title, text = nil, "终端已退出（130，通常由 Ctrl+C 中断）"
  elseif status then
    title, text = nil, "终端异常退出，退出码 " .. status .. "，请检查终端输出"
  elseif code and (msg.level == "error" or msg.level == "warn") then
    label, text = code, translations[text] or body
  elseif msg.level == "info" and title == "项目会话" then
    icon, label, hl, title = "󰉋", title, "Directory", nil
  end

  out:append(" " .. icon .. "  " .. label, hl)
  out:append(string.rep(" ", math.max(0, 8 - vim.fn.strdisplaywidth(label))) .. "  │  ", "FloatBorder")
  if title and title ~= "" then out:append(title .. "  ", "Title") end
  out:append(text .. " ", "NormalFloat")
end

return {
  "folke/noice.nvim",
  lazy = false,
  dependencies = { "MunifTanjim/nui.nvim" },
  config = function(_, opts)
    require("noice.text.format.formatters").compact_notice = notice
    require("noice").setup(opts)
  end,
  opts = {
    cmdline = { enabled = true, view = "cmdline_popup" },
    popupmenu = { enabled = true, backend = "nui" },
    notify = { enabled = true, view = "mini" },
    messages = {
      enabled = true,
      view = "mini",
      view_error = "mini",
      view_warn = "mini",
    },
    lsp = {
      progress = { enabled = true, view = "mini" },
      message = { enabled = true, view = "mini" },
      hover = { enabled = true },
      signature = { enabled = true },
    },
    routes = {
      -- 只过滤普通写入回显，保留错误和格式化结果。
      { filter = { event = "msg_show", kind = "bufwrite" }, opts = { skip = true } },
    },
    views = {
      mini = {
        position = { row = 3, col = -3 },
        border = { style = "rounded" },
        align = "left",
        format = { "{compact_notice}" },
        timeout = 3500,
        win_options = { winblend = 0 },
      },
    },
  },
}
