-- 检查启动状态、补全和输出窗口，特别关注首次加载与后续调用是否一致。
local api = vim.api

local function check_startup()
  local groups = {
    FormatOnSave = 2, SQLFileTabs = 1, LocalLog = 4,
    EditorTabColors = 1, ReloadNvimConfig = 18, ReloadLeaderKeymaps = 1,
  }
  local function counts()
    for group, n in pairs(groups) do
      assert(#api.nvim_get_autocmds({ group = group }) == n, group)
    end
  end
  counts()
  dofile(vim.fn.stdpath("config") .. "/init.lua")
  counts()
end

local function check_blink(dir)
  local source = vim.fn.stdpath("config") .. "/lua/editor/plugins/blink_cmp.lua"
  local reload = require("editor.blink_reload").reload
  local live = require("blink.cmp.config")
  local keymap = live.keymap
  local file = dir .. "/blink.lua"
  vim.fn.writefile({ 'return { opts = { keymap = "invalid" } }' }, file)
  assert(not pcall(reload, file))
  assert(live.keymap == keymap and live.keymap["<Tab>"])
  vim.fn.writefile({
    "local spec = dofile(" .. string.format("%q", source) .. ")",
    'spec.opts.keymap["<C-y>"] = { "accept", "fallback" }',
    "return spec",
  }, file)
  reload(file)
  assert(live.keymap == keymap and live.keymap["<C-y>"][1] == "accept")
  reload(source)
  assert(live.keymap == keymap and not live.keymap["<C-y>"])
end

local function check_output()
  local win = api.nvim_get_current_win()
  local buf = require("ui.output").open("a\n\nb", { readonly = true })
  assert(vim.bo[buf].buftype == "nofile" and not vim.bo[buf].modifiable and not vim.bo[buf].swapfile)
  assert(vim.deep_equal(api.nvim_buf_get_lines(buf, 0, -1, false), { "a", "", "b" }))
  vim.cmd.close()
  assert(not api.nvim_buf_is_valid(buf) and api.nvim_get_current_win() == win)
end

return function(dir)
  check_startup()
  check_blink(dir)
  check_output()
end
