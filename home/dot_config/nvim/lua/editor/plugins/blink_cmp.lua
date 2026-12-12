-- 统一管理插入模式补全。候选来源按文件类型追加，SQL 模板来自 snippets/sql.json，参数提示由各连接对应的服务提供。
return {
  "saghen/blink.cmp",
  -- 读文件前注册 LSP 补全能力。未命名缓冲区首次输入也要生效。
  event = { "BufReadPre", "BufNewFile", "InsertEnter" },
  cmd = "BlinkCmp",
  ft = { "sql", "mysql", "plsql" },
  version = "*",
  config = function(_, opts) require("editor.blink_reload").setup(opts) end,
  opts = {
    keymap = {
      -- 逐项声明按键。动作返回未处理时继续尝试后面的动作，最后交还给编辑器。
      preset = "none",
      ["<Tab>"] = {
        "select_and_accept",
        function()
          local line = vim.api.nvim_get_current_line()
          local col = vim.api.nvim_win_get_cursor(0)[2]

          if line:match("^%s*$") and col == 0 and vim.bo.indentexpr ~= "" then
            return vim.keycode("<C-f>")
          end
        end,
        "fallback",
      },
      ["<C-n>"] = { "select_next", "show", "fallback" },
      ["<C-p>"] = { "select_prev", "show", "fallback" },
      ["<C-Space>"] = { "show", "fallback" },
      ["<C-e>"] = { "cancel", "fallback" },
      ["<M-j>"] = { "snippet_forward", "fallback" },
      ["<M-k>"] = { "snippet_backward", "fallback" },
    },

    sources = {
      default = { "lsp", "path", "buffer" },
      providers = {
        grip = { name = "Grip", module = "database.completion", async = true, score_offset = 20 },
      },
      -- inherit_defaults 让 SQL 保留通用来源。模板在 snippets/sql.json 中按前缀管理。
      per_filetype = {
        sql = { "grip", "snippets", inherit_defaults = true },
        plsql = { "grip", inherit_defaults = true },
      },
    },

    completion = {
      menu = {
        -- 声明 Lua 函数名时不自动弹出候选，仍可用 Ctrl+Space 手动补全。
        auto_show = function(ctx)
          if vim.bo[ctx.bufnr].filetype ~= "lua" then return true end
          local prefix = ctx.line:sub(1, ctx.cursor[2])
          return not prefix:match("^%s*local%s+function%s+[%w_]*$")
              and not prefix:match("^%s*function%s+[%w_%.:]*$")
        end,
      },
      documentation = { auto_show = true },
      -- 接受函数候选时由 blink.cmp 补括号。
      accept = { auto_brackets = { enabled = true } },
    },

    -- 优先使用 Rust 匹配器。
    fuzzy = {
      implementation = "prefer_rust_with_warning",
      -- 设为零只禁用拼写纠错，仍可使用模糊匹配。
      max_typos = 0,
      frecency = { enabled = true }
    },

    -- 只配置编辑代码时的补全。
    cmdline = { enabled = false },
  },
}
