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
