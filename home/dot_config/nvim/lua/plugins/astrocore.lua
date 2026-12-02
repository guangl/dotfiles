-- AstroCore provides a central place to modify mappings, vim options, autocommands, and more!
-- Configuration documentation can be found with `:h astrocore`
-- NOTE: We highly recommend setting up the Lua Language Server (`:LspInstall lua_ls`)
--       as this provides autocomplete and documentation while editing

---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    -- Configure core features of AstroNvim
    features = {
      large_buf = { size = 1024 * 256, lines = 10000 }, -- set global limits for large files for disabling features like treesitter
      autopairs = true, -- enable autopairs at start
      cmp = true, -- enable completion at start
      diagnostics = { virtual_text = true, virtual_lines = false }, -- diagnostic settings on startup
      highlighturl = true, -- highlight URLs at start
      notifications = true, -- enable notifications at start
    },
    -- Diagnostics configuration (for vim.diagnostics.config({...})) when diagnostics are on
    diagnostics = {
      virtual_text = true,
      underline = true,
    },
    -- passed to `vim.filetype.add`
    filetypes = {
      -- see `:h vim.filetype.add` for usage
      extension = {
        foo = "fooscript",
      },
      filename = {
        [".foorc"] = "fooscript",
      },
      pattern = {
        [".*/etc/foo/.*"] = "fooscript",
      },
    },
    -- vim options can be configured here
    options = {
      opt = { -- vim.opt.<key>
        relativenumber = true, -- sets vim.opt.relativenumber
        number = true, -- sets vim.opt.number
        spell = false, -- sets vim.opt.spell
        signcolumn = "yes", -- sets vim.opt.signcolumn to yes
        wrap = false, -- sets vim.opt.wrap
      },
      g = { -- vim.g.<key>
        -- configure global vim variables (vim.g)
        -- NOTE: `mapleader` and `maplocalleader` must be set in the AstroNvim opts or before `lazy.setup`
        -- This can be found in the `lua/lazy_setup.lua` file
      },
    },
    -- Mappings can be configured through AstroCore as well.
    -- NOTE: keycodes follow the casing in the vimdocs. For example, `<Leader>` must be capitalized
    mappings = {
      -- first key is the mode
      n = {
        -- Reference pickers remain available through Snacks.picker.
        ["<Leader>fh"] = false, -- help
        ["<Leader>fr"] = false, -- registers
        ["<Leader>fm"] = false, -- man pages
        ["<Leader>fk"] = false, -- keymaps
        ["<Leader>fC"] = false, -- commands
        ["<Leader>fn"] = false, -- notification history
        ["<Leader>fu"] = false, -- undo history

        ["<Leader>li"] = false, -- :checkhealth vim.lsp
        ["<Leader>gT"] = false, -- stash list in lazygit

        -- Theme and appearance controls.
        ["<Leader>ft"] = false, -- colorschemes
        ["<Leader>ub"] = false, -- light/dark background
        ["<Leader>uz"] = false, -- color previews
        ["<Leader>uu"] = false, -- URL highlighting
        ["<Leader>ul"] = false, -- statusline
        ["<Leader>ut"] = false, -- tabline
        ["<Leader>u|"] = false, -- indent guides
        ["<Leader>ug"] = false, -- sign column
        ["<Leader>u>"] = false, -- fold column
        ["<Leader>uS"] = false, -- conceal markup
        ["<Leader>uy"] = false, -- syntax highlighting
        ["<Leader>uZ"] = false, -- zen mode

        -- Infrequent changes to editing defaults.
        ["<Leader>uA"] = false, -- rooter autochdir
        ["<Leader>uC"] = false, -- global completion
        ["<Leader>ua"] = false, -- automatic pairs
        ["<Leader>up"] = false, -- paste mode
        ["<Leader>uN"] = false, -- toggle notifications for UI settings

        ["<Leader>fO"] = false, -- use fo for recent files across directories
        ["<Leader>ld"] = false, -- gl opens the same diagnostic float

        -- Buffer sort menu and its five sort orders.
        ["<Leader>bs"] = false,
        ["<Leader>bse"] = false,
        ["<Leader>bsi"] = false,
        ["<Leader>bsm"] = false,
        ["<Leader>bsp"] = false,
        ["<Leader>bsr"] = false,

        -- Individual maintenance actions are accessible via :Lazy and :Mason.
        ["<Leader>pi"] = false,
        ["<Leader>pS"] = false,
        ["<Leader>pu"] = false,
        ["<Leader>pU"] = false,
        ["<Leader>pM"] = false,

        -- Use the regular terminal for CLI tools and <Leader>gg for lazygit.
        ["<Leader>tn"] = false, -- Node
        ["<Leader>tp"] = false, -- Python
        ["<Leader>tt"] = false, -- btm
        ["<Leader>tu"] = false, -- gdu
        ["<Leader>tl"] = false, -- lazygit

        -- Keep named sessions and last-session restore.
        ["<Leader>SS"] = false, -- save directory session
        ["<Leader>SF"] = false, -- choose directory session
        ["<Leader>S."] = false, -- load current directory session
        ["<Leader>SD"] = false, -- delete directory session
        ["<Leader>St"] = false, -- save one tab

        -- The debugger already exposes these actions on F5, F9, F10 and F11.
        ["<Leader>dc"] = false, -- continue
        ["<Leader>db"] = false, -- toggle breakpoint
        ["<Leader>do"] = false, -- step over
        ["<Leader>di"] = false, -- step into

        -- Specialized tabline split and close actions.
        ["<Leader>b\\"] = false,
        ["<Leader>b|"] = false,
        ["<Leader>bl"] = false,
        ["<Leader>br"] = false,

        -- navigate buffer tabs
        ["]b"] = {
          function() require("astrocore.buffer").nav(vim.v.count1) end,
          desc = "Next buffer",
        },
        ["[b"] = {
          function() require("astrocore.buffer").nav(-vim.v.count1) end,
          desc = "Previous buffer",
        },

        -- mappings seen under group name "Buffer"
        ["<Leader>bd"] = {
          function()
            require("astroui.status.heirline").buffer_picker(
              function(bufnr) require("astrocore.buffer").close(bufnr) end
            )
          end,
          desc = "Close buffer from tabline",
        },

        -- tables with just a `desc` key will be registered with which-key if it's installed
        -- this is useful for naming menus
        -- ["<Leader>b"] = { desc = "Buffers" },

        -- setting a mapping to false will disable it
        -- ["<C-S>"] = false,
        ["<Leader>r"] = {
          function() require("utils.runner").run() end,
          desc = "Run Current File",
        },
      },
    },
  },
}
