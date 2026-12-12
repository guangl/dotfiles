-- 空格 c 分组。从普通模式进入插入模式后再请求候选，保证补全位置与实际插入位置一致。
return {
  {
    "b",
    function()
      vim.api.nvim_create_autocmd("InsertEnter", {
        buffer = 0,
        once = true,
        callback = function()
          vim.schedule(function()
            if vim.api.nvim_get_mode().mode == "i" then require("blink.cmp").show() end
          end)
        end,
      })
      vim.cmd.startinsert()
    end,
    desc = "进入插入模式并显示补全",
  },
}
