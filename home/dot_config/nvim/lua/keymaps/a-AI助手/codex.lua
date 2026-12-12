-- 空格 a 分组。把文件路径、当前行或选区作为上下文发给 Codex。发送后焦点转入会话，便于继续提问。
local function send(msg)
  return function()
    require("sidekick.cli").send({
      name = "codex",
      msg = msg,
      focus = true
    })
  end
end

local function toggle()
  require("sidekick.cli").toggle({
    name = "codex",
    focus = true,
  })
end

local function prompt()
  require("sidekick.cli").prompt({
    cb = function(_, text)
      if text then
        require("sidekick.cli").send({
          name = "codex",
          text = text,
          focus = true,
        })
      end
    end,
  })
end

return {
  -- 会话管理
  { "a", toggle, desc = "打开或隐藏 Codex" },
  { "p", prompt, desc = "选择提示词" },

  -- 上下文
  { "f", send("{file}"), desc = "发送当前文件路径" },
  { "l", send("{line}"), desc = "发送当前行" },
  { "v", send("{selection}"), mode = "x", desc = "发送选中代码" },

  -- 代码分析
  { "e", send("请用中文解释 {position} 附近的代码"), desc = "解释代码" },
  { "r", send("请重构 {position} 所在的函数，保持原有功能不变"), desc = "重构代码" },
  { "o", send("请分析 {position} 所在函数的性能并提出优化建议"), desc = "性能优化" },
  { "t", send("请问 {position} 所在的函数编写单元测试"), desc = "生成单元测试" },
  { "d", send("请分析并修复以下诊断问题: {diagnostics}"), desc = "修复诊断问题" },
  { "g", send("请审查当前项目 Git 未提交修改，指出潜在问题"), desc = "审查 Git 修改" },

  -- 可视模式
  { "e", send("请用中文详细解释以下代码: \n{selection}"), mode = "x", desc = "解释选中代码" },
  { "r", send("请重构以下代码，保持原有功能不变: \n{selection}"), mode = "x", desc = "重构选中代码" },
  { "o", send("请分析并修复以下代码的性能: \n{selection}"), mode = "x", desc = "优化选中代码" },
  { "t", send("请为以下代码编写单元测试: \n{selection}"), mode = "x", desc = "为选中代码生成测试" }
}
