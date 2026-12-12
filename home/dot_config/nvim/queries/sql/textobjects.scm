; SQL 文本对象的捕获名与 Lua 映射对应。inner 选择内部内容，outer 额外包含操作所需的边界。
; 分号与 statement 同级。选整条语句时带上分号，选内部时保留原分隔符。
(program
  (statement) @block.inner @block.outer
  .
  ";"? @block.outer)

(create_function) @function.outer
(function_body (statement) @function.inner)

; 第一个实参带后逗号，其余实参带前逗号，删除单个参数后仍可继续编辑。
(invocation
  "("
  .
  parameter: (term) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(invocation
  "," @parameter.outer
  .
  parameter: (term) @parameter.inner @parameter.outer)

(function_arguments
  .
  (function_argument) @parameter.inner @parameter.outer
  .
  ","? @parameter.outer)

(function_arguments
  "," @parameter.outer
  .
  (function_argument) @parameter.inner @parameter.outer)
