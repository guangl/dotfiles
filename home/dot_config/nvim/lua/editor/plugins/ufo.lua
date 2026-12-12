-- 打开文件时尽量展开所有折叠。普通文件优先用语法树划分范围，缺少解析器时回退到缩进。
return {
  "kevinhwang91/nvim-ufo",
  event = { "BufReadPost", "BufNewFile", "InsertEnter" },
  cmd = { "UfoAttach", "UfoDetach", "UfoDisable", "UfoDisableFold", "UfoEnable", "UfoEnableFold", "UfoInspect" },
  dependencies = { "kevinhwang91/promise-async" },
  init = function()
    vim.opt.foldlevel = 99
    vim.opt.foldlevelstart = 99
  end,
  opts = {
    provider_selector = function(_, ft, bt)
      if bt ~= "" or ft == "bigfile" or ft == "log" then return "" end
      return { "treesitter", "indent" }
    end,
  },
}
