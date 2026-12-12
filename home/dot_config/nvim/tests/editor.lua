-- 检查编辑动作对光标、参数文本和时间戳的处理，验证替换后的实际内容。
local api = vim.api

local function check_cursor_and_params()
  local buf = api.nvim_create_buf(false, true)
  api.nvim_buf_call(buf, function()
    local input, default = vim.ui.input, nil
    vim.ui.input = function(opts) default = opts.default end
    local function prompt(line, at, expected)
      api.nvim_set_current_line(line)
      api.nvim_win_set_cursor(0, { 1, line:find(at, 1, true) - 1 })
      require("editor.time").prompt()
      assert(default == expected, line .. " → " .. tostring(default))
    end
    prompt("ts=-1704038400,", "704", "-1704038400")
    prompt("时间=(-1ms), next=123", "ms", "-1ms")
    prompt("ts=1000ms, end=-2s", "-", "-2s")
    prompt("id_123", "123", "")
    vim.ui.input = input

    local matches = require("database.dm_params").matches
    api.nvim_buf_set_lines(buf, 0, -1, false, { "", " \t", "  PARAMS (SEQNO, TYPE, DATA) = {(1, INT, 7)}" })
    assert(matches(buf))
    api.nvim_buf_set_lines(buf, 0, 1, false, { "ordinary text" })
    assert(not matches(buf))
    api.nvim_buf_set_lines(buf, 0, -1, false, { "", "\t" })
    assert(not matches(buf))
  end)
  api.nvim_buf_delete(buf, { force = true })
end

local function check_time()
  local time = require("editor.time")
  for _, stamp in ipairs({
    "1000", "1000ms", "0ms", "-1ms", "-1", "10003536000s", "1704038400123",
    "1704038400", "12345678901", "-123456789012", "946656000123",
  }) do
    assert(time.convert(time.convert(stamp)) == stamp, stamp)
  end
  for _, date in ipairs({
    "1970-01-01 08:00:01.000", "2000-01-01 00:00:00.123", "2287-01-01 00:00:00", "9999-12-31 23:59:59.123",
  }) do
    assert(time.convert(time.convert(date)) == date, date)
  end
  assert(not time.convert("123xs") and not time.convert("12345678901234"))
  assert(not time.convert("2024-02-31 12:00:00"))
end

local function check_edits()
  vim.cmd.enew()
  vim.bo.undofile = false
  vim.opt.clipboard = ""
  local function edit(lines, keys, expected)
    api.nvim_buf_set_lines(0, 0, -1, false, lines)
    api.nvim_win_set_cursor(0, { 1, 0 })
    api.nvim_feedkeys(vim.keycode(keys), "mx", false)
    local result = api.nvim_buf_get_lines(0, 0, -1, false)
    assert(vim.deep_equal(result, expected), keys .. " " .. vim.inspect(result))
  end
  local z = vim.fn.getreginfo("z")
  edit({ "O'Brien", "", " 中文 " }, "VG dei", { "IN ('O''Brien', '中文')" })
  edit({ "x中文y" }, "llvh deq", { "x'中文'y" })
  edit({ "甲", "乙" }, "VG dec", { "甲,", "乙" })
  assert(vim.deep_equal(z, vim.fn.getreginfo("z")))
  edit({ "b", "a", "b" }, " ed", { "b", "a" })
  edit({ "b", "a", "0" }, "Vj es", { "a", "b", "0" })
  edit({ "abc" }, " ebaiw'", { "'abc'" })
  edit({ "a=1", "bbb=2" }, "VG ea=<CR>", { "a   = 1", "bbb = 2" })

  -- 拦截剪贴板写入，检查多行参数及日志前缀，不影响系统剪贴板。
  local setreg, copied = vim.fn.setreg, nil
  vim.fn.setreg = function(reg, value)
    assert(reg == "+")
    copied = value
  end
  local record = { "PARAMS(SEQNO, TYPE, DATA) = {(1, VARCHAR, '甲", "", "O''Brien'), (2, INT, 7)}" }
  local expected = "甲\n\nO'Brien\n7"
  local log = vim.deepcopy(record)
  log[1] = "[INFO] " .. log[1]
  edit(log, "VG dl", log)
  assert(copied == expected)
  copied = nil
  local source = api.nvim_get_current_buf()
  api.nvim_buf_set_lines(source, 0, -1, false, record)
  local tick = api.nvim_buf_get_changedtick(source)
  vim.cmd.Format()
  assert(copied == expected and vim.bo.buftype == "nofile")
  assert(vim.deep_equal(api.nvim_buf_get_lines(0, 0, -1, false), { "甲", "", "O'Brien", "7" }))
  assert(api.nvim_buf_get_changedtick(source) == tick)
  vim.cmd.close()
  vim.fn.setreg = setreg
end

return function()
  check_time()
  check_cursor_and_params()
  check_edits()
end
