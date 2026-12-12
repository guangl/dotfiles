-- 按 SQL 文件类型展开模板，检查生成的语句及达梦视图名中的美元符号是否原样保留。
return function()
  local sources = require("blink.cmp.config").sources
  assert(not vim.tbl_contains(sources.default, "snippets"))
  assert(sources.per_filetype.sql.inherit_defaults and vim.tbl_contains(sources.per_filetype.sql, "snippets"))

  -- 展开后保留字面量 $，并给视图名加双引号以兼容 sql-formatter 的默认方言。
  local source = require("blink.cmp.sources.snippets").new({ get_filetype = function() return "sql" end })
  local context = { id = 1, cursor = { 1, 0 }, bounds = { start_col = 1 }, get_line = function() return "" end }
  local expected = {
    sel = "SELECT *\nFROM table_name\nWHERE 1 = 1;",
    dmsess = '"V$SESSIONS"', dmlock = '"V$TRXWAIT"', dmspace = '"V$TABLESPACE"',
    dmpara = '"V$DM_INI"', dmsql = '"V$SESSIONS"',
  }
  source:get_completions(context, function(result)
    for _, item in ipairs(result.items) do
      local prefix = item.label
      if expected[prefix] then
        local parsed = require("blink.cmp.sources.snippets.utils").safe_parse(item.textEdit.newText)
        local sql = tostring(assert(parsed, prefix))
        assert(sql:match("^SELECT%s[^;]+;$") and sql:find(expected[prefix], 1, true), prefix)
        if prefix == "dmsql" then assert(sql:find("STATE = 'ACTIVE'", 1, true)) end
        expected[prefix] = nil
      end
    end
  end)
  assert(not next(expected), "未找到 SQL 片段：" .. vim.inspect(expected))
end
