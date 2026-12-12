-- 检查补全热加载的可逆性。反复切换配置后监听器数量应保持稳定，无效声明不能覆盖当前设置。
-- 用临时插件声明模拟保存、删除选项和校验失败，绝不改动实际配置。
return function(dir)
  local reload = require("editor.blink_reload").reload
  local config = require("blink.cmp.config")
  local trigger = require("blink.cmp.completion.trigger")
  assert(vim.wait(3000, function() return trigger.buffer_events ~= nil end), "blink.cmp 未就绪")
  local source = vim.fn.stdpath("config") .. "/lua/editor/plugins/blink_cmp.lua"
  local target = dir .. "/blink.lua"
  local function change(line)
    local text = ("local spec = dofile(%q)\n%s\nreturn spec"):format(source, line)
    vim.fn.writefile(vim.split(text, "\n", { plain = true }), target)
    reload(target)
  end
  local menu, signature = config.completion.menu.enabled, config.signature.enabled
  local sources = vim.deepcopy(config.sources.default)
  local listeners = #trigger.show_emitter.listeners
  for _ = 1, 2 do
    change([[
      spec.opts.completion.menu = { enabled = false }
      spec.opts.signature = { enabled = true }
      spec.opts.sources.default = { "buffer" }
    ]])
    assert(not config.completion.menu.enabled and config.signature.enabled)
    assert(vim.deep_equal(config.sources.default, { "buffer" }))
    assert(not pcall(change, 'spec.opts.keymap.preset = "invalid-preset"'))
    assert(not config.completion.menu.enabled and config.signature.enabled)
    reload(source)
    assert(config.completion.menu.enabled == menu and config.signature.enabled == signature)
    assert(vim.deep_equal(config.sources.default, sources))
    assert(#trigger.show_emitter.listeners == listeners, "补全监听器数量发生变化")
  end
end
