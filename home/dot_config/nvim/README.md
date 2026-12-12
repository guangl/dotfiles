# 我的 Neovim 配置

普通模式按 **空格** 查看中文菜单，再按分类和动作。例如按 `空格 ff` 查文件，按 `空格 df` 格式化 SQL。每一级都可以停下来查看提示。按 `空格 ?` 搜索快捷键，按 Esc 取消。

旧键位已替换，详见[新旧按键对照表](KEYMAPS.md)。以下按键都以空格开头。选区操作先用 v 或 V 选择文本。

| 分类 | 功能 | 动作键 |
| --- | --- | --- |
| f | 文件 | f 查文件，b 切换缓冲区，r 最近文件，n 新建，w 保存，p 完整路径，y 用 Yazi 定位，d 浏览工作目录 |
| fe | 文件编码 | u 按 UTF-8 重读，b 按 GBK 重读，g 按 GB18030 重读，c 选择保存编码 |
| fl | 日志 | g 按编码搜索日志，h 切换高亮，r 切换只读模式 |
| s | 搜索与待办 | g 搜正文，l 搜当前文件，w 搜光标词，r 恢复搜索，k 切换结果列表，b 批量替换，q 查 JSON/YAML，t 搜待办，n/p 下一处或上一处待办 |
| c | 代码与诊断 | o 文件大纲，g 跳到定义，u 查看引用，t 切换顶部上下文，p 项目诊断，d 本行诊断，l 文件诊断，f 格式化，r 重命名，a 代码操作，i 按缩进插入，b 插入并补全 |
| e | 文本编辑 | a 对齐，s 排序，d 去重，t 时间转换，u 撤销历史，r 寄存器 |
| eb | 包围符号 | a 添加，d 删除，r 替换 |
| m | 跳转与多光标 | s 快速跳转，n 下一处匹配加光标，a 全部匹配加光标，j/k 向下或向上加光标 |
| z | 折叠 | a 切换，c 全部折叠，o 全部展开，p 预览 |
| d | 数据库与 SQL | n 新建查询，c 选择连接，q 打开 Grip，f 格式化，l 提取达梦参数，p 选择参数 Buffer，r 执行选区（仅可视模式） |
| de | SQL 值处理（选区） | i 生成 IN 条件，q 加单引号，c 加逗号 |
| g | Git | g 打开 LazyGit，s 查看修改文件，f 文件历史，b 当前行历史，n/p 下一个或上一个改动块，h 预览改动块，a 暂存或取消暂存改动块 |
| w | 窗口 | v 左右分屏，h 上下分屏，m 连续切换与调整，x 关闭窗口 |
| t | 标签页 | n 新建，s 在新标签打开当前文件，h/l 上一个或下一个，x 关闭，o 关闭其他标签页，1–9 直达。Kitty 中也可直接按 ⌘1–9 |
| p | 项目与终端 | p 运行项目，t 运行测试，s 打开浮动终端，h 隐藏终端，w 保存会话，r 恢复当前项目，l 恢复上次会话，f 选择项目会话 |
| b | 断点与调试 | b 切换断点，B 条件断点，r 选择调试目标，c 继续，n 跳过，i 进入，o 跳出，x 结束，l 重跑，D 清空断点，u 面板，e 查看表达式 |
| r | Rust 开发 | F 火焰图，r 运行，R 选择参数并运行，n 新建参数配置，p 编辑当前参数，x 删除配置，c 选择运行目标，t 项目测试，T 选择测试 |
| h | 帮助与配置 | c 查配置文件，e 编辑配置入口，m 管理语言工具，p 管理插件，n 消息历史，i 安装环境，q 退出 Neovim |

**包围与对齐**　普通模式按 `saiw'` 给当前单词加单引号，`sr'"` 把外层单引号换成双引号，`sd"` 删除双引号。选中文字后按 `sa)` 加圆括号。用 V 选中多行，按 `gA` 或 `空格 e a` 后输入 `=` 预览对齐，回车确认，Esc 取消。保留原生 `ga` 查看字符编码。

**项目搜索**　`空格 s b` 打开 Grug Far，默认搜索当前工作目录。先核对 Paths 和匹配结果，普通模式按 `\r` 执行替换。注释中的 `TODO:` 和 `FIXME:` 自动高亮，`空格 s t` 搜索待办。

**搜索结果**　`空格 s l` 在当前缓冲区模糊查找，大文件改用原生 `/` 搜索。在 Snacks 搜索窗口按 Ctrl+Q 将选中项送到 Quickfix，未选择时送入全部结果。按 `空格 s k` 开关列表。Quicker 的结果列表只读，在列表里按 `>` 向前后各多展开两行，按 `<` 收起。展开会加载匹配文件，查大日志时建议先缩小范围。

**代码阅读**　支持的 Tree-sitter 语法自动显示彩色嵌套括号。窗口至少 14 行时，顶部最多显示 3 行代码上下文，按 `空格 c t` 切换。折叠默认展开，优先使用 Tree-sitter，回退到缩进折叠。大纲、定义和引用需要语言服务器支持。`空格 c p` 列出当前项目已有的诊断，不会额外扫描整个项目。

**语法级编辑**　直接按下面的键，无需先按空格。`vaf` 选整个函数，`yif` 复制函数体，`cia` 改一个参数，`daa` 删除一个参数。在 SQL 中用 `vak` 选整条顶层语句（含分号），`vik` 只选正文，`]k` 跳到下一条。选取和交换都不会执行 SQL。

| 对象 | 选整个 / 内部 | 上一个 / 下一个起点 | 与上一个 / 下一个交换 |
| --- | --- | --- | --- |
| 函数 | `vaf` / `vif` | `[f` / `]f` | `<F` / `>F` |
| 参数 | `vaa` / `via` | `[a` / `]a` | `<A` / `>A` |
| 代码块 | `vak` / `vik` | `[k` / `]k` | `<K` / `>K` |
| 类、条件、循环 | `vac` / `vic`、`va?` / `vi?`、`vao` / `vio` | — | — |

把跳转键的字母改为大写可跳到末尾。仅注册当前语法支持的操作，并跳过大文件、日志和特殊缓冲区。支持参数的文件中，原来的 `[a` / `]a` 参数列表切换可用 `:previous` / `:next`。

**底部状态栏**　所有分屏共用一条状态栏，跟随当前窗口。左边显示模式、Git 分支、增删改统计、文件名和修改或只读标记。右边显示诊断、语言服务器、类型、编码、换行符、最近读取或保存时的磁盘大小，以及 `行/总行:字节列` 和进度。窄窗口自动精简内容。顶部标签栏仍按标签页显示。

**Git**　LazyGit 和修改文件列表优先使用当前文件所在仓库。Gitsigns 在行号旁标记增删改，按 `空格 g h` 预览，`空格 g a` 将光标处的改动块加入暂存区，若该处仅有已暂存改动则取消暂存。`空格 g f` 和 `空格 g b` 分别浏览当前文件、当前行的提交历史，回车关闭预览，不会切换提交。

**大文件优化**　文件超过 1.5 MiB 或平均每行超过 1000 字节时，Snacks 自动切换到 bigfile 模式。

**编码**　打开文件时依次检测 BOM、UTF-8、GB18030（兼容常用 GBK），最后回退到 Latin-1。可用 `:set fenc?` 查看结果。本机通过 `~/.local/bin/nvim` 启动，使用 Homebrew GNU libiconv。启动器在 `~/.local/lib/nvim-gnu-iconv/launch`，检测到 Neovim 版本路径变化后自动重新构建副本。直接运行 `/opt/homebrew/bin/nvim` 仍使用系统库。误判时可手动重读。未保存的修改会阻止重读。

用 `空格 f e c` 选择保存编码，再用 `:w` 写入。首次保存跳过自动格式化。如果手动重读后仍有非法 UTF-8 字节，转换和首次写入都会中止，并提示行号和字节位置。请用原文件编码重新读取或修正内容。选好保存编码后再编辑，首次写入前会重新检查能否无损转换。只读日志需先用 `空格 f l r` 退出阅读模式。

**日志**　自动高亮 .log、.LOG、.log.数字及 .trc 文件中的时间、线程号、错误和警告等。大日志自动只读，每行仅前 512 字节参与高亮。打开时仍会读取完整文件。保存时直接在缓冲区内检查首个非空行，判断是否为达梦参数日志。

**跨文件查日志**　按 `空格 f l g`，选择 UTF-8 或 GB18030（兼容 GBK）下的关键词、错误、警告或线程号。打开日志时从它所在的目录递归查找，其他情况从工作目录查找。搜索包含被忽略的日志，默认不预读文件，最多显示 10,000 条。关键词按原文匹配，线程号输入数字。选错误或警告会直接搜索，之后输入内容可继续筛选。Ctrl+Q 等搜索完成后打开结果列表。

**文本**　排序和去重默认处理全文，用 v/V 选区时处理涉及的整行。排序按字符串升序，去重区分大小写和空格。时间转换支持 Unix 时间戳和本地时间 `YYYY-MM-DD HH:MM:SS[.mmm]`，可选择复制结果。纯数字最多 10 位按秒解析，11–13 位按毫秒解析，也可用 `s` 或 `ms` 指定单位。日期转时间戳时，如果纯数字会被误判，结果会保留单位，例如 `1000ms`。光标停在 `ts=-1000ms,` 的数值上按 `空格 e t`，输入框会填入 `-1000ms`。

**SQL 编辑**　用 v/V 选中每行一个原始值，再按 `空格 d e i`，例如两行 A 和 O'Brien 会变成 `IN ('A', 'O''Brien')`。三个操作都会去掉首尾空白并跳过空行。加逗号时最后一行不加。只修改选区，不执行 SQL。

**SQL 模板**　在 `sql` 文件类型的插入模式输入前缀，选中模板后按 Tab 展开。用 Alt+j / Alt+k 切换占位符。模板只插入文本，达梦模板需在相应数据库和权限下手动执行。

| 前缀 | 用途 |
| --- | --- |
| `sel` | SELECT 查询，依次填写列、表、条件 |
| `dmsess` | 查看达梦会话 |
| `dmlock` | 查看锁等待与阻塞会话 |
| `dmspace` | 查看表空间总页数、已用页数与使用率 |
| `dmpara` | 按参数名查询当前值和文件值，默认查 PORT |
| `dmsql` | 查看其他活动会话的 SQL |

**SQL 标签**　从 Yazi、文件搜索或最近文件（`空格 f r`、`:RecentFiles`）打开多个 SQL 文件，每个文件占一个标签。按 `空格 d n` 新建查询，`:saveas 文件名.sql` 保存。普通模式用 `gt` / `gT` 切换标签。

**Grip 数据库**　空格 d c（`:GripConnect`）选择已配置的连接。空格 d q 打开查询窗口，或在 SQL 文件中用 v/V 选中 SQL 后按空格 d r。使用当前 Grip 连接，执行前请核对目标。

**Grip 函数和对象补全**　在 SQL 或 PL/SQL 编辑区，优先使用当前 Buffer 的 `b:db`，再使用 Grip 全局连接。插入模式输入 `subs`，用 Ctrl+n / Ctrl+p 选择函数并查看签名、用途和示例。输入左括号或逗号显示参数提示，Ctrl+s 手动查看。用 `SELECT t. FROM 表名 t` 测试别名列。复杂 SQL 建议显式指定列别名。

- DuckDB、PostgreSQL、Oracle 使用独立的 Grip 补全源。首次进入插入模式时后台读取目录，最多缓存三个连接。对象变更后执行 `:GripRefreshCompletion`。需密码的连接先成功执行一次使用绑定驱动的查询，补全不会主动询问密码。SQL 文本只在本机解析，解析范围为光标前后各 300 行。
- DuckDB 和 PostgreSQL 可显示数据库原生说明，常见内置函数优先显示中文。Oracle 使用本地常用函数说明。重载按参数数量提示，不推断表达式类型。缺少说明的函数只列出可用签名。
- 达梦连接单独启动 `~/.local/bin/dm-lsp`。默认提供离线内置函数。读取在线对象需要启动 Neovim 前提供与连接一致的 `DM_LSP_HOST`、`DM_LSP_PORT`、`DM_LSP_USER`、`DM_LSP_PASSWORD`，不读取 Grip 密码。手动加载独立版 nvim.lua 的会话请专用于达梦。

**SQL 参数绑定**　在已连接达梦、DuckDB、PostgreSQL 或 Oracle 的 SQL 窗口选中含参数占位符的 SELECT，按 `空格 d r`。Grip 查询面板的执行键也支持自动打开参数分屏。字符串、双引号标识符和注释里的问号会跳过。

首次执行时，SQL 编辑区右侧会打开参数 Buffer 并进入插入模式。每行一个值，按 `Esc` 退出插入模式即完成输入。参数数量正确时自动回到编辑区执行一次，也可用 `Ctrl+s` 提交。数量不符时留在分屏中修改。普通模式按 `q` 关闭分屏。参数按连接和 SQL 分开保存在 `stdpath("state")/sql-params`，仅当前用户可读写，内容为明文。重新打开时自动回填，分屏仍打开时重复执行同一条 SQL 会直接使用当前值。手动通过 `空格 d p` 选择的 Buffer 不参与自动保存。

例如 `SELECT ? AS A, ? AS B FROM DUAL` 对应另一个 Buffer 的两行 `007` 和 `O'Brien`。每行按文本绑定，无需加引号，空行也占一个参数，单独一行 `\N` 表示数据库 NULL。支持直接选择完整的达梦 PARAMS 记录或未修改的提取分屏，按出现顺序保留多行值和未加引号的 NULL。提取分屏编辑后按普通逐行文本读取。所有驱动都将查询与参数分开传递，编辑区保留原 SQL。

| 数据库 | 支持的占位符 | 当前 SQL Buffer 的临时连接示例 |
|---|---|---|
| DuckDB | `?`、`$1`、`$name` | `:let b:db = 'duckdb::memory:'` |
| PostgreSQL | `?`、`$1` | `:let b:db = 'postgresql://user@localhost:5432/dbname'` |
| Oracle | `?`、`:1`、`:name` | `:let b:db = 'oracle://user@localhost:1521/service'` |
| 达梦 | `?`、`$1`、`$name`、`:name` | `:let b:db = 'dameng://user@localhost:5238'` |

一条查询只用一种参数类型（问号、编号或命名）。达梦的 `$name` 和 `:name` 可以混用，同名忽略大小写。例如 `SELECT $2, $1, $2 FROM DUAL` 只需两行参数，按第 2、1、2 行的顺序绑定。编号从 1 开始，参数行号对应编号。命名参数按首次出现顺序填写，重复名称共用一行。DuckDB 文件可用 `duckdb:/绝对路径/文件.duckdb`。

DuckDB、PostgreSQL 的带参查询和 Oracle 查询通过独立 Python 进程执行，每次新建连接，无法共享临时表或会话设置。DuckDB 文件只读打开。Oracle 使用服务名连接，分页语法需要 12c 及以上版本。Oracle 和需要密码的 PostgreSQL 带参查询使用隐藏输入，手动输入的密码只在当前 Neovim 进程中复用。普通 Grip 窗口中的 DuckDB 和 PostgreSQL 无参查询继续使用原生适配器。

重建驱动环境可运行 `uv venv --python 3.13 ~/.local/share/nvim/sql-bind`，再运行 `uv pip install --python ~/.local/share/nvim/sql-bind/bin/python duckdb 'psycopg[binary]>=3.2' oracledb 'sqlglot==30.40.0'`。

**达梦参数**　普通模式按 `空格 d l` 或对以 PARAMS 开头的参数记录运行 `:Format`，结果会复制到剪贴板并显示在临时分屏中，原文件保持不变。关闭分屏后结果缓冲区会清除。选中完整记录再按 `空格 d l` 只复制结果，支持带时间戳的日志前缀。两种方式都保留参数值内的换行。

**达梦**　DM8-5238 使用 rust-dameng，首次连接时隐藏输入密码，留空取消。成功后按用户名、主机和端口在当前 Neovim 进程内复用密码。驱动返回错误后下次重新输入，退出后不保留。Grip 按只读模式打开，仅接收以 SELECT 开头且内部不含分号的单条查询，每次独立连接，最多返回 200 行。表浏览限当前用户，暂不提供主外键信息。SYSDBA 本身仍有写权限。

驱动程序位于 `~/.local/share/nvim/bin/nvim-dameng`。更新本机 rust-dameng 后可在 `~/.codex/task-archives/projects/nvim-dameng` 运行 `cargo build --locked && install -m755 target/debug/nvim-dameng ~/.local/share/nvim/bin/`。

**SQL 格式化**　用 `空格 d f` 格式化全文或选区。选区两端的空格、制表符和换行会保留，避免和选区外的单词连在一起。如果待格式化内容包含非法 UTF-8 字节，`:Format` 和 `空格 d f` 都会停止并保留原文。请按原文件编码重读后再试。

文件类型为 `mysql` 或 `plsql` 时默认使用对应方言。可用 `:let b:sql_dialect = "postgresql"` 指定当前文件的格式化方言，DuckDB 可用 duckdb，Oracle 可用 plsql。

**DuckDB 工作区**　用 `nvim 文件.duckdb`、`:edit 文件.duckdb`、Yazi、文件搜索或最近文件打开。左侧显示表与视图，右上是 SQL 编辑区，右下显示结果。每次查询由 Grip 适配器调用上面的 Python 驱动，只读连接，最多显示 200 行。

- 左侧回车预览，`i` 在编辑区插入查询。`Ctrl-h/j/k/l` 切换面板，`K` 查看帮助。
- `Ctrl-Enter` 或 `空格 d q r` 执行光标所在的语句或选区。多条语句用分号分隔。`空格 d q e` 查看执行计划，`空格 d q f` 格式化。右侧参数分屏每行一个值，按 Esc 完成输入并执行。
- `空格 d q n` 或 `空格 d n` 新建同库查询标签。在工作区用文件选择器打开 .sql 文件会使用当前数据库，各标签分别保留结果。
- 编辑区 `q` 或 `:q` 关闭本组面板。临时查询按数据库和标签编号保存至 `stdpath("state")/sql-drafts`，下次打开相同编号时恢复。普通 .sql 文件仍需手动保存。

**SQL 专属按键**　在 `sql`、`mysql`、`plsql` 中选中文字后，按 `g/` 包裹块注释，按 `g+` 包裹 SQL Hint。在普通 SQL 文件中可用 Ctrl+h/j/k/l 切换窗口。切换到其他文件类型后，这些局部映射会解除，原有按键恢复。

**连续操作窗口**　按 `空格 w m` 进入，小写 hjkl 切换窗口，大写 H/L 减宽或加宽，J/K 降低或增高，= 均分，Esc 退出。

**插入补全**　在插入模式输入前缀，用 Ctrl+n / Ctrl+p 切换候选，按 Tab 接受当前候选。没有候选时 Tab 正常缩进。Ctrl+Space 显示候选，Ctrl+e 取消补全，Alt+j / Alt+k 跳转片段占位。空格直接输入。SQL 编辑区使用同一套按键，候选来自语言服务器、路径和缓冲区。

**主页命令**　n 对应 `:NewFile`，f 对应 `:FindFiles`（fd），r 对应 `:RecentFiles`，g 对应 `:GrepText`（rg），p 对应 `:RecentProjects`，s 对应 `:LastSession`，c 对应 `:FindConfig`，e 对应 `:EditConfig`。五个搜索命令可带关键词，例如 `:FindConfig mini_p`、`:FindFiles init.lua`、`:GrepText 最近项目`。

**终端与主页**　在浮动终端输入命令时，空格会送给 shell。用 Vim 原生的 Ctrl-\、Ctrl-N 回到终端普通模式，再按空格 p h 隐藏终端。Snacks 主页按 f 查找文件，按 g 搜索正文，按 c 查找 Neovim 配置文件，按 e 编辑 init.lua，按 r 查看最近文件，按 p 查看最近项目。输入 :lua Snacks.dashboard.open() 可重新打开主页。回到普通模式后可使用空格菜单。Yazi 和选择浮窗内还可使用插件自带的导航操作。

**浮动终端**　普通模式按 `空格 p s` 打开第一个终端，按 `2 空格 p s` 打开第二个。再次使用相同编号可回到对应终端。终端里快速按两次 Esc，再按 q 隐藏，输入 exit 回车退出 shell。

**Rust 火焰图**　在 Rust 文件按 `空格 r F`（大写 F）。多个可执行目标时输入编号。使用当前参数预设运行一次带调试符号的 Release 程序，采样最多 5 秒，由 Safari 打开 SVG。图中包含线程等待时间，极短任务可能没有足够样本。浮窗会保留报告路径和程序输出。

**Rust 调试**　在 Rust 文件中按 `空格 b b` 设置断点，等待 rust-analyzer 就绪后按 `空格 b r` 选择可执行文件或测试。停下时左侧展示变量、调用栈和断点，底部是调试控制台。适配器优先使用 PATH 中的 lldb-dap，macOS 也会通过 xcrun 查找。默认由 LLDB 直接启动，控制台用于查看输出和调试命令，不提供交互式标准输入。

**Rust 程序参数**　在 Rust 源文件里按 `空格 r n`，输入配置名称，再输入程序参数，例如 `--input "日志 01.txt" --verbose`。保存后按 `空格 r r` 或 `空格 p p` 运行。程序参数自动放在 `cargo run --` 后，支持单双引号和空参数，不展开环境变量或通配符。测试和 `空格 r c` 选择的独立目标不使用这些参数。

`空格 r R` 选择配置并立即运行，选“无参数”可恢复默认。`空格 r p` 编辑当前配置，未选配置时新建。`空格 r x` 确认后删除。相同参数复用运行中的终端，不同参数可同时运行。配置按项目目录保存在 `~/.local/share/nvim/rust-args/`，重启后仍有效。参数为明文，请勿保存密码或令牌。

**项目测试**　`空格 p t` 与运行项目使用独立终端。再次按下时会回到仍在运行的测试。启动前仅保存当前已命名且有改动的文件。Rust 使用 `cargo test`，Go 使用 `go test ./...`，Node.js 使用项目包管理器的 `run test`，Python 使用 pytest，优先使用项目的 .venv。无法判断时会询问命令。

**项目会话**　正常退出交互窗口时，自动保存有文件窗口的每个项目。重启后在主页按 `s`，或在普通模式按 `空格 p l` 恢复上次会话。`空格 p w` 手动保存当前项目，`空格 p r` 恢复当前项目，`空格 p f` 按保存时间选择项目。每个项目保留一份最新布局。优先按 Git 仓库区分项目，再按项目标记或工作目录识别。无界面测试进程退出时不自动保存。

会话保留文件路径、标签、分屏和光标位置。只恢复仍存在的普通文件，跳过未命名 SQL、Grip、终端、Quickfix 和大文件。未保存的正文不写入会话，恢复前若有未保存的修改会提示并中止。恢复时仅替换完全由本次恢复文件组成的标签，其他标签保持打开。新会话放在 `~/.local/share/nvim/sessions-personal/`，与旧 AstroNvim 的会话分开。

## 配置怎样启动

`init.lua` 先应用编辑器选项并启动 lazy.nvim，再显式调用各模块的 `setup()` 注册命令、标签栏、文件类型处理、保存和热加载事件。重复执行入口会重建这些事件组，不会重复启动插件管理器。增删插件仍需重启。

- 保存时，`files/save.lua` 先检查编码，再调用 `editor/format.lua`。编码校验失败会取消写入，格式化失败会保留当前内容并在写入后提示。重试时只显示本次的结果。
- `:Format` 和保存时的格式化按达梦参数、SQL、LSP 的顺序选择处理方式。保存时跳过大文件，也不会提取达梦参数。SQL 快捷键与命令共用 `database/actions.lua` 的编码和方言检查。
- 如果多个语言服务器都支持格式化，优先选择当前语言配置的服务器，其余按名称和客户端编号排序，只执行一个。等待期间若内容或文件类型已变化，丢弃过期的格式化结果。用 `空格 s q` 查询 JSON 或 YAML 后，如果已切换窗口或修改内容，查询结果不会再弹出。
- 空格键映射在启动时注册，提示菜单由 which-key 稍后加载。更新 `blink_cmp.lua` 时，删除的选项会恢复为启动时保存的插件默认值。
- 主页和命令共用 `files/navigation.lua` 中的八个入口。新增入口时在这里定义按键、标题和动作，主页与命令会一起更新。
- 语言工具只处理已加载的普通文件，跳过 bigfile。手动安装和打开文件时触发的 Tree-sitter 安装共用队列，同一个解析器只安装一次。

## 配置热装载

在 Neovim 内保存立即生效。其他编辑器保存或替换文件后，目录监听会合并短时间内的重复事件。同一份内容只应用一次。出现“重载失败”时先修正报错再保存。Lua 初始化失败会尝试恢复旧事件组，脚本语法或导入失败时保留正在工作的补全进程。

- 可直接重载 `lua/config/` 下的 options、commands、reload，以及 ui/statusline、ui/tabline、files/open、files/save、editor/log 对应的 Lua 文件。原有 blink.cmp、mini.pairs、Tokyo Night 和快捷键热加载继续生效。
- SQL 支持 `lua/database/` 下的 editor、completion、dm_completion、bound_query，以及 `scripts/grip_complete.py` 和 `snippets/sql.json`。已打开的 SQL 窗口会更新按键。补全源和脚本更新后，下次请求会重新读取目录。临时查询和参数 Buffer 无需关闭。
- 修改 `ui/plugins/snacks.lua` 会重绘缩进线和代码块边界。选择器和主页的选项在下次打开时读取。Noice 支持调整参数提示的自动弹出。Tree-sitter 上下文、文本对象和 Flash 支持刷新选项。
- 修改 `lua/language/*.lua` 时，已启用的对应语言服务会重新连接，其他服务保持运行。rust-analyzer 由 rustaceanvim 接管，修改 `language/plugins/rustaceanvim.lua` 可推送工作区设置。启动命令等初始化参数需要重启服务。
- 已安装 nvim-dap 时，调试期间暂不重建界面，结束调试后再保存一次 `language/plugins/dap.lua`。尚未加载的插件会在首次使用时读取新选项。新增依赖、加载条件和不支持重复初始化的插件仍需重启。
- 项目运行、参数、会话、文本编辑、格式化、编码和导航模块会更新已有快捷键。已运行的终端任务继续执行，下次调用使用新逻辑。
- 热装载只处理已登记文件。新增插件、其他未登记模块仍需重启。达梦函数说明随 Rust 程序编译，更新二进制后需重启该服务。数据库对象变化时仍用目录刷新命令。

## 改哪一个文件

下表路径都相对于 ~/.config/nvim/lua/。每个功能自己的 plugins/ 目录放 lazy.nvim 插件声明，一个插件一个文件。新文件会在下次启动时被发现。

| 想改什么 | 文件或目录 |
| --- | --- |
| 行号、缩进、剪贴板 | config/options.lua |
| 增删空格菜单或普通模式快捷键 | keymaps/；目录名决定前缀，文件内定义动作键。例如 d-数据库与 SQL/ 下的 f 就是空格 d f |
| 插入模式补全键、候选来源、函数括号 | editor/plugins/blink_cmp.lua，保存后更新；热加载实现放在 editor/blink_reload.lua |
| 保存流程、格式化分派和达梦参数提取 | files/save.lua、editor/format.lua、database/dm_params.lua |
| 语言配置 | language/ 下每种语言一个 Lua 文件，language/tools/servers.lua 统一注册并选择服务器 |
| 自动接入与环境安装 | language/tools/ 下的 filetype.lua、lsp.lua、mason.lua、treesitter.lua、install.lua |
| SQL 局部按键、编辑动作、外部格式化器和值处理 | database/editor.lua、database/actions.lua、database/formatter.lua、database/values.lua |
| 缓冲区变化检查、选区、行操作和时间转换 | editor/buffer.lua、editor/selection.lua、editor/text.lua、editor/time.lua |
| 文件编码和日志模式 | config/options.lua、files/encoding.lua、editor/log.lua、editor/log_search.lua |
| Git 改动、结果列表、代码上下文 | editor/plugins/ 下的 gitsigns.lua、quicker.lua、treesitter_context.lua |
| SQL 模板 | 配置根目录的 snippets/sql.json，来源在 editor/plugins/blink_cmp.lua |
| Yazi、打开文件、jq/yq 查询和临时分屏 | files/plugins/yazi.lua、files/open.lua、files/query.lua、ui/output.lua |
| 项目识别与运行命令、终端管理 | project/command.lua、project/run.lua |
| 项目会话 | project/session.lua、project/plugins/resession.lua |
| 语法级编辑 | editor/textobjects.lua、editor/plugins/treesitter_textobjects.lua，SQL 规则在配置根目录的 queries/sql/textobjects.scm |
| 全局底部状态栏 | ui/statusline.lua |
| 主页入口与布局、通知、主题和标签栏 | files/navigation.lua、ui/dashboard.lua、ui/plugins/noice.lua、ui/plugins/tokyonight.lua、ui/tabline.lua |
| 命令、插件加载与配置热加载 | config/commands.lua、config/lazy.lua、config/reload.lua |
| 菜单解析与快捷键监听 | config/keymap_loader.lua 解析和校验，config/keymap_apply.lua 更新和回滚映射，config/keymap_menu.lua 监听目录并刷新菜单 |

快捷键目录里的新增、修改和删除会自动刷新菜单。组合已有插件快捷键时可用 `{ "a", "gA", remap = true, desc = "预览对齐" }`。同一模式下，动作键不能作为其他按键的前缀（例如同时定义动作 a 和 ab）。热加载会将 `<Space>` 和实际空格视为同一个按键。按键冲突或文件解析失败时保留原菜单。修改其他模块后重启 Neovim，确保新代码已加载。

## 验证配置

在配置根目录运行完整测试。测试只使用独立的 Neovim 进程和 `~/.codex/task-archives/projects/` 下的临时目录，退出时清理测试文件。测试不会执行数据库查询或启动项目。

```sh
nvim --headless -i NONE '+luafile tests/smoke.lua' +qa!
```

`tests/smoke.lua` 检查语法和命令，`tests/regression.lua` 依次调用以下测试模块。每个模块返回一个接收临时目录的函数。

| 模块 | 主要检查 |
| --- | --- |
| config_reload、reload_extra | 保存、外部替换、失败恢复和事件去重 |
| runtime | 重复初始化、补全热加载和临时分屏 |
| keymaps | 菜单注册、前缀冲突、等价按键和更新失败回滚 |
| language | 服务器选择、缓冲区过滤和模拟解析器安装 |
| navigation | 主页命令、文件名、窗口复用和项目运行命令选择 |
| encoding | GBK 转存、非法字节保护、首次保存与编辑后复查 |
| sql | 局部快捷键恢复、格式化编码保护、选区边界和保存重试 |
| editor | 时间戳、排序去重、包围对齐、SQL 值处理和达梦参数提取 |
| edit_safety | 格式化期间切换标签或修改内容、选区边界、含 NUL 字节的编码检查、异步查询 |
| completion | 补全菜单、签名提示和候选来源的反复切换、校验失败和恢复默认值 |
| plugins | 插件加载、菜单、上下文开关、只读 Quickfix 展开和收起 |
| log_search | 日志过滤、编码、错误与警告、线程号、关键词转义 |
| sql_snippets | 六个 SQL 模板的补全来源和展开文本 |
| project_test | 项目测试命令选择、终端隔离、复用和保存范围 |
| session | 会话隔离、未保存内容保护、重复恢复、分屏与光标位置 |
| textobjects | 语法选取、跳转、交换、操作符和文件类型切换 |
| statusline | 宽度适配、中文和特殊字符、只读标记、文件大小、LSP 和诊断 |

选区边界测试使用可控的格式化结果。检测到本机安装了 `sql-formatter` 时，还会运行实际的 MySQL 注释格式化和 GBK 文件保存测试。
