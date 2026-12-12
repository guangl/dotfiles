-- 空格 d 分组。从达梦日志提取绑定参数。整段解析与复制当前选区分别处理，方便按需取值。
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
