-- 空格 s 分组。根据当前文件类型选择 jq 或 yq，查询读取缓冲区中的现有文本，包含未保存的编辑。
return {
  { "q", function() require("files.query")() end, desc = "查询当前 JSON 或 YAML" },
}
