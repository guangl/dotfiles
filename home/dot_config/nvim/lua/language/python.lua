return "pylsp", {
  filetypes = { "python" },
  settings = {
    pylsp = {
      plugins = {
        autopep8 = { enabled = true },
        yapf = { enabled = false },
      },
    },
  },
}, "python-lsp-server"
