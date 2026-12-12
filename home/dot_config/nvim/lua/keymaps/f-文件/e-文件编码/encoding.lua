local encoding = require("files.encoding")
return {
  { "u", encoding.reopen("utf-8"), desc = "按 UTF-8 重新打开" },
  { "b", encoding.reopen("gbk"), desc = "按 GBK 重新打开" },
  { "g", encoding.reopen("gb18030"), desc = "按 GB18030 重新打开" },
  { "c", encoding.convert, desc = "转换保存编码" },
}
