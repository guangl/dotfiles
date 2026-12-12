local sql = require("database.values").action
return {
  { "i", sql("in"), mode = "x", desc = "生成 IN 条件" },
  { "q", sql("quote"), mode = "x", desc = "逐行加单引号" },
  { "c", sql("comma"), mode = "x", desc = "逐行加逗号" },
}
