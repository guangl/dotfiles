-- 空格 t 分组。从其他标签页选择目标文件，在独立标签中对比，保留原有标签布局。
local api = vim.api

-- 选择其他标签页进行对比
local function compare()
  if vim.bo.buftype ~= "" then
    return vim.notify("请先切换到要对比的文件")
  end

  local origin = api.nvim_get_current_tabpage()
  local choices = {}

  -- 收集其他标签页中的文件
  for i, tab in ipairs(api.nvim_list_tabpages()) do
    local buf = api.nvim_win_get_buf(api.nvim_tabpage_get_win(tab))

    if tab ~= origin and buf ~= api.nvim_get_current_buf() and vim.bo[buf].buftype == ""
    then
      local name = vim.fn.fnamemodify(
        api.nvim_buf_get_name(buf), ":~:."
      )

      choices[#choices + 1] = {
        buf = buf,
        label = i .. " " .. (name ~= "" and name or "[未命名]"),
      }
    end
  end

  if #choices == 0 then
    return vim.notify("没有其他可对比的文件标签页")
  end

  -- 使用 Snacks Picker 选择对比文件
  require("snacks").picker.select(choices, {
    prompt = "选择对比标签页",
    format_item = function(item)
      return item.label
    end,
  }, function(item)
    if not item or not api.nvim_buf_is_valid(item.buf) then
      return
    end

    -- 在独立标签页中左右对比
    vim.cmd("tab split")
    vim.t.compare_origin = origin

    vim.cmd("diffthis")
    vim.cmd("rightbelow vertical sbuffer " .. item.buf)
    vim.cmd("diffthis")
  end)
end

-- 退出对比，返回原来的标签页
local function close()
  local origin = vim.t.compare_origin

  if not origin then
    return vim.notify("当前不是标签页对比视图")
  end

  vim.cmd("tabclose")

  if api.nvim_tabpage_is_valid(origin) then
    api.nvim_set_current_tabpage(origin)
  end
end

return {
  { "d", compare, desc = "选择标签页对比" },
  { "D", close, desc = "退出标签页对比" }
}
