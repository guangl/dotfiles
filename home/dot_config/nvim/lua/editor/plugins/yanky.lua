-- 最近一百次复制记录仅保存在内存中。与系统剪贴板同步，复制和粘贴后短暂高亮目标区域。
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
