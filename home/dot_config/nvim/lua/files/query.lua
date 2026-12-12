-- 把当前缓冲区通过标准输入送给 jq 或 yq。表达式作为独立参数传入，结果显示在只读窗口。
local api = vim.api
local snapshot = require("editor.buffer").snapshot
local commands = {
  json = { "jq", "--monochrome-output", "--" },
  yaml = { "yq", "eval", "--no-colors", "--expression" },
}

local function show_result(tool, result)
  if result.code ~= 0 or (result.signal or 0) ~= 0 then
    local message = vim.trim(result.stderr or "")
    return vim.notify(message ~= "" and message or "查询失败", vim.log.levels.ERROR, { title = tool })
  end
  local text = (result.stdout or ""):gsub("\n$", "")
  require("ui.output").open(text, { readonly = true })
end

local function query_buffer()
  local command = commands[vim.bo.filetype]
  if not command then
    vim.notify("当前查询支持 JSON 和 YAML 文件", vim.log.levels.WARN)
    return
  end

  local tool = command[1]
  if vim.fn.executable(tool) ~= 1 then return vim.notify("未找到 " .. tool, vim.log.levels.ERROR) end
  local buf, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
  local unchanged = snapshot(buf)
  -- 同时核对窗口、缓冲区和内容版本，防止跨窗口返回的异步结果打断当前操作。
  local function current()
    return unchanged() and api.nvim_get_current_win() == win and api.nvim_get_current_buf() == buf
  end
  vim.ui.input({ prompt = tool .. " 表达式：", default = "." }, function(expr)
    if not expr or vim.trim(expr) == "" or not current() then return end

    local input = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
    local args = vim.list_extend(vim.list_slice(command), { expr })
    local ok, err = pcall(vim.system, args, { stdin = input, text = true }, vim.schedule_wrap(function(result)
      if not current() then
        return vim.notify("原窗口或内容已变化，已忽略查询结果", vim.log.levels.INFO, { title = tool })
      end
      show_result(tool, result)
    end))
    if not ok then vim.notify(tostring(err), vim.log.levels.ERROR, { title = tool }) end
  end)
end

return query_buffer
