-- 空格 d e 分组。仅在可视模式处理逐行值。菜单只选择输出形式，引号和逗号由 database/values.lua 统一生成。
local sql = require("database.values").action
return {
  { "i", sql("in"), mode = "x", desc = "生成 IN 条件" },
  { "q", sql("quote"), mode = "x", desc = "逐行加单引号" },
  { "c", sql("comma"), mode = "x", desc = "逐行加逗号" },
}
