-- 空格 g 分组。先按当前文件定位 Git 仓库，再尝试工作目录。仓库根目录决定 Git 界面的操作范围。
local function with_repo(action)
  return function()
    local root = vim.fs.root(0, ".git") or vim.fs.root(vim.fn.getcwd(), ".git")
    if not root then
      vim.notify("当前文件和工作目录都不在 Git 仓库中", vim.log.levels.WARN)
      return
    end
    action({ cwd = root })
  end
end

return {
  { "g", with_repo(function(opts) Snacks.lazygit(opts) end), desc = "打开 LazyGit" },
  {
    "s",
    with_repo(function(opts)
      opts.title = "Git 修改文件"
      Snacks.picker.git_status(opts)
    end),
    desc = "查看 Git 修改文件",
  },
}
