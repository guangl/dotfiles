return {
  {
    "l",
    function()
      local message, level = require("database.dm_params").extract(vim.api.nvim_get_current_buf())
      vim.notify(message, level)
    end,
    desc = "提取达梦 PARAMS 并复制",
  },
  {
    "l",
    function() require("database.dm_params").copy_selection() end,
    mode = "x",
    desc = "复制选中的达梦参数",
  },
}
