-- 允许 YAML 语言服务器处理格式化请求，是否发起请求由编辑器的格式化入口决定。
return "yamlls", {
  settings = {
    yaml = { format = { enable = true } },
  },
}, "yaml-language-server"
