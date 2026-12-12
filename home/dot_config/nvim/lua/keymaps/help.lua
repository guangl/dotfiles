-- 在空格前缀下直接绑定问号，搜索所有已注册映射，无需先选择功能组。
return {
  {
    "?",
    function() require("snacks").picker.keymaps({ title = "搜索快捷键" }) end,
    desc = "搜索快捷键",
  },
}
