-- pylsp 负责 Python 编辑支持。启用 autopep8 并关闭 yapf，避免同一格式化请求由两个插件处理。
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
