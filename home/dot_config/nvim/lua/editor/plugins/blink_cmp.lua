return {
  "saghen/blink.cmp",
  version = "*",
  config = function(_, opts) require("editor.blink_reload").setup(opts) end,
  opts = {
    keymap = {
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
      per_filetype = {
        sql = { "snippets", inherit_defaults = true },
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
      max_typos = 0,
      frecency = { enabled = true }
    },

    -- 只配置编辑代码时的补全。
    cmdline = { enabled = false },
  },
}
