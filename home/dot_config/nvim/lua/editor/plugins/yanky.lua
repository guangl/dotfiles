return {
  "gbprod/yanky.nvim",
  lazy = false,
  opts = {
    ring = {
      history_length = 100,
      storage = "memory",
    },
    system_clipboard = {
      sync_with_ring = true,
    },
    highlight = {
      on_put = true,
      on_yank = true,
      timer = 200
    },
  },
}
