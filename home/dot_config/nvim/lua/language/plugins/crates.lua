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
