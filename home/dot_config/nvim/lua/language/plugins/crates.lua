-- 只在读取或新建 Cargo.toml 时加载。通过 LSP 提供依赖版本补全、悬停信息和代码操作。
return {
  "saecki/crates.nvim",
  tag = "stable",
  event = { "BufRead Cargo.toml", "BufNewFile Cargo.toml" },
  opts = {
    lsp = {
      enabled = true,
      actions = true,
      completion = true,
      hover = true
    },
  },
}
