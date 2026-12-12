-- 关闭独立的批量安装插件，避免与当前按文件类型触发的工具安装流程重复。
return {
  "WhoIsSethDaniel/mason-tool-installer.nvim",
  dependencies = { "mason-org/mason.nvim" },
  enabled = false
}
