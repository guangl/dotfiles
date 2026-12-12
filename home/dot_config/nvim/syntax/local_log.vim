" 日志级别与时间、线程分别匹配。使用默认高亮链接，让当前主题决定具体颜色。
syntax case ignore
syntax match LocalLogTime /\d\{4}[-\/]\d\d[-\/]\d\d[ T]\d\d:\d\d:\d\d\%([.,]\d\+\)\?/
syntax match LocalLogThread /\<\%(tid\|thread\%([_-]\?id\)\?\)\s*[:=#-]\?\s*\d\+\>/
syntax match LocalLogThread /\[\d\+\]/
syntax keyword LocalLogError ERROR FATAL PANIC EXCEPTION
syntax keyword LocalLogWarn WARN WARNING
syntax keyword LocalLogInfo INFO
syntax keyword LocalLogDebug DEBUG TRACE
highlight default link LocalLogError DiagnosticError
highlight default link LocalLogWarn DiagnosticWarn
highlight default link LocalLogInfo DiagnosticOk
highlight default link LocalLogDebug Comment
highlight default link LocalLogTime Constant
highlight default link LocalLogThread Identifier
let b:current_syntax = 'local_log'
