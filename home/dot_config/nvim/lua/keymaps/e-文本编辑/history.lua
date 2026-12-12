-- 空格 e 分组。撤销历史用于回看编辑版本，寄存器列表用于检查复制或删除后保存的文本。
return {
  { "u", function() Snacks.picker.undo({ title = "撤销历史" }) end, desc = "查看撤销历史" },
  { "r", function() Snacks.picker.registers({ title = "寄存器" }) end, desc = "查看寄存器" },
}
