-- 空格 r 分组。区分整个 Cargo 项目和单个运行目标，参数预设的新增、编辑和删除由项目模块管理。
local project = require("project.run")

local function rust(action)
  return function()
    if vim.bo.filetype ~= "rust" then
      return vim.notify("请在 Rust 源文件中使用")
    end

    if type(action) == "function" then return action() end
    vim.cmd("RustLsp " .. action)
  end
end

local function profile(action)
  return rust(function() require("project.rust_args").manage(action) end)
end

return {
  { "r", rust(project.run), desc = "浮窗运行 Rust 项目" },
  { "R", profile("run"), desc = "选择参数配置并运行" },
  { "n", profile("new"), desc = "新建参数配置" },
  { "p", profile("edit"), desc = "编辑当前运行参数" },
  { "x", profile("delete"), desc = "删除参数配置" },
  { "c", rust("runnables"), desc = "选择 Rust 运行目标" },
  { "F", rust(project.flamegraph), desc = "运行并打开 Rust 火焰图" },
  { "t", rust(project.test), desc = "浮窗运行 Rust 项目测试" },
  { "T", rust("testables"), desc = "选择测试目标" },
  { "m", rust("expandMacro"), desc = "展开宏" },
  { "e", rust("explainError"), desc = "解释编译错误" },
  { "a", rust("codeAction"), desc = "Rust 代码操作" },
}
