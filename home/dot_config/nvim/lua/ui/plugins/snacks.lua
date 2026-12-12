-- 集中管理选择器、终端和图片预览。Markdown 的本地相对图片路径以当前文档所在目录为基准。
local function resolve_image(file, src)
  if not file:match("%.md$") or src:match("^%a[%w+.-]*:") then return end
  local path = src
  if src:sub(1, 1) ~= "/" then
    path = vim.fs.joinpath(vim.fs.dirname(file), src)
    if vim.fn.filereadable(path) == 0 then
      -- Hexo 可将图片放在与文章同名的目录里。
      path = vim.fs.joinpath(vim.fn.fnamemodify(file, ":r"), src)
    end
  end
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" then return end
  if not path:lower():match("%.svg$") or vim.fn.executable("qlmanage") == 0 then return path end

  -- Quick Look 能保留 SVG 中的 CSS 变量和中文字体。原图更新时重新生成。
  local key = vim.fn.sha256(path .. ":" .. stat.mtime.sec .. ":" .. stat.mtime.nsec)
  local dir = vim.fs.joinpath(vim.fn.stdpath("cache"), "markdown-svg", key)
  local png = vim.fs.joinpath(dir, vim.fs.basename(path) .. ".png")
  if vim.fn.filereadable(png) == 0 then
    vim.fn.mkdir(dir, "p")
    vim.system({ "qlmanage", "-t", "-s", "1600", "-o", dir, path }):wait(2000)
  end
  return vim.fn.filereadable(png) == 1 and png or path
end

local function search(title, cmd)
  return {
    title = title,
    cmd = cmd,
    confirm = require("files.open").confirm,
    hidden = true,
    ignored = false,
    exclude = { ".git" },
  }
end

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  opts = {
    notifier = { enabled = false },
    bigfile = { enabled = true },

    -- 缩进提示线
    indent = {
      enabled = true,
      animate = { enabled = false },

      -- 普通缩进线
      indent = {
        enabled = true,
        char = "|",
      },

      -- 高亮光标所在的代码块
      scope = {
        enabled = true,
        char = "|",
        underline = false,
      },

      -- 显示代码块起止边界
      chunk = {
        enabled = true,
        char = {
          corner_top = "╭",
          corner_bottom = "╰",
          horizontal = "-",
          vertical = "|",
          arrow = "-",
        },
      },
    },

    image = {
      enabled = true,
      formats = {},
      resolve = resolve_image,
      doc = { inline = true, max_height = 24 },
      math = { enabled = false },
    },

    picker = {
      enabled = true,

      win = {
        input = {
          wo = {
            virtualedit = "onemore",
          },
        },
      },

      sources = {
        files = search("查找文件", "fd"),
        grep = search("搜索正文"),
        grep_word = search("搜索光标下的词"),
      },
    },

    input = { enabled = false },

    -- 主页由 Snacks 居中，避免全局 scrolloff 随菜单光标滚动整个页面。
    styles = { dashboard = { wo = { scrolloff = 0 } } },
    dashboard = require("ui.dashboard"),
  },
}
