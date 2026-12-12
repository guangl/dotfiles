-- Sidekick 只接入命令行助手。关闭行内建议和终端复用器，右侧窗口显示会话，提示词模板中的占位符由插件展开。
return {
  "folke/sidekick.nvim",

  cmd = { "Sidekick" },

  opts = {
    -- 关闭 Copilot 编辑建议
    nes = {
      enabled = false
    },

    cli = {
      -- 右侧分屏
      win = {
        layout = "right",
      },
      -- 不依赖 tmux
      mux = {
        enabled = false
      },

      -- 自定义中文提示词
      prompts = {
        explain = "请用中文详细解释以下代码: {this}",
        fix = "请分析并修复以下代码的问题: {this}",
        optimize = "请分析以下代码的性能问题并提出优化建议: {this}",
        refactor = "请重构以下代码，保持原有功能不变: {this}",
        tests = "请为以下代码编写单元测试: {this}",
        review = "请审查以下代码，指出潜在问题: {this}",
        diagnostics = "请分析并修复以下诊断问题: {diagnostics}"
      },
    },
  },
}
