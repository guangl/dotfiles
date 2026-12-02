local dialects = {
  "duckdb",
  "postgresql",
  "sqlite",
  "plsql",
  "sql",
}

local function format_sql(opts)
  if vim.fn.executable "sql-formatter" ~= 1 then
    vim.notify("未安装 sql-formatter", vim.log.levels.ERROR)
    return
  end

  local dialect = vim.b.sql_dialect or "sql"

  local input = table.concat(vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false), "\n")

  local result = vim
    .system({
      "sql-formatter",
      "-l",
      dialect,
    }, {
      stdin = input,
      text = true,
    })
    :wait()

  if result.code ~= 0 then
    vim.notify(result.stderr or "格式化失败", vim.log.levels.ERROR)
    return
  end

  local output = (result.stdout or ""):gsub("\n$", "")

  vim.api.nvim_buf_set_lines(0, opts.line1 - 1, opts.line2, false, vim.split(output, "\n", { plain = true }))
end

local function select_dialect()
  local buf = vim.api.nvim_get_current_buf()
  vim.ui.select(dialects, { prompt = "SQL 格式化方言" }, function(choice)
    if choice and vim.api.nvim_buf_is_valid(buf) then vim.b[buf].sql_dialect = choice end
  end)
end

return {
  {
    "AstroNvim/astrocore",
    opts = {
      commands = {
        SqlFormat = { format_sql, range = "%", desc = "格式化 SQL" },
        SqlDialect = { select_dialect, desc = "选择 SQL 格式化方言" },
      },
    },
  },
}
