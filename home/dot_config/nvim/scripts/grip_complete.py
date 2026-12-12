# 从连接读取数据库目录，在本地分析编辑中的 SQL。标准输入首行传连接信息，后续各行按请求编号返回补全或签名。
"""Read only fixed catalog queries. User SQL stays in the local parser."""

import json
import os
import re
import sys
from collections import defaultdict
from contextlib import closing
from urllib.parse import unquote, urlsplit

from sqlglot import ErrorLevel, exp, parse_one
from sqlglot.errors import SqlglotError
from sqlglot.optimizer.scope import Scope, traverse_scope

# Descriptions are scoped to builtins. User-defined routines keep their own comments.
HELP = {
    "substr": "从指定位置截取字符串。首字符位置为 1，省略长度时截取到末尾。\n\n示例  SUBSTR('abcdef', 2, 3) → bcd",
    "substring": "从指定位置截取子串，可指定长度。",
    "substrb": "按字节位置和字节长度截取子串。",
    "length": "返回输入的长度。对文本按字符计数。",
    "lengthb": "返回字符串的字节数。",
    "upper": "将字母转换为大写。",
    "lower": "将字母转换为小写。",
    "trim": "去除字符串两端的指定字符，默认去除空格。",
    "ltrim": "去除字符串左端的指定字符。",
    "rtrim": "去除字符串右端的指定字符。",
    "lpad": "在字符串左侧填充字符，直到达到指定长度。",
    "rpad": "在字符串右侧填充字符，直到达到指定长度。",
    "concat": "将多个字符串连接起来。",
    "replace": "用新文本替换匹配的子串。",
    "regexp_replace": "用指定文本替换符合正则表达式的内容。",
    "regexp_substr": "提取符合正则表达式的子串。",
    "instr": "返回子串的位置，未找到时返回 0。",
    "abs": "返回绝对值。",
    "mod": "返回除法余数。",
    "round": "按指定精度四舍五入，或按日期单位取整。",
    "trunc": "按指定精度或日期单位截断。",
    "ceil": "向上取整。",
    "floor": "向下取整。",
    "sqrt": "计算平方根。",
    "power": "计算指定底数的幂。",
    "to_char": "按指定格式将日期或数值转换为字符串。",
    "to_date": "将字符串按指定格式转换为日期。\n\n示例  TO_DATE('2026-12-13', 'YYYY-MM-DD')",
    "to_number": "按指定格式将字符串转换为数值。",
    "date_trunc": "将日期或时间截断到指定单位。\n\n示例  date_trunc('month', current_timestamp)",
    "add_months": "在日期上增加指定月数，负数表示向前推算。",
    "last_day": "返回日期所在月份的最后一天。",
    "months_between": "计算两个日期之间相隔的月数。",
    "count": "COUNT(*) 统计所有行，COUNT(expr) 只统计非空值。",
    "avg": "计算非空值的平均数。",
    "max": "返回最大值。",
    "min": "返回最小值。",
    "sum": "对非空数值求和。",
    "coalesce": "从左到右返回第一个非空值。",
    "nullif": "两个参数相等时返回 NULL，否则返回第一个参数。",
    "nvl": "第一个参数为 NULL 时返回替代值。\n\n示例  NVL(NULL, 0) → 0",
    "nvl2": "第一个参数非空时返回第二个参数，否则返回第三个参数。",
    "decode": "依次比较候选值，返回首个匹配的结果。",
    "dbms_output.put_line": "将一行文本写入会话输出缓冲区。",
    "sys_context": "读取命名空间中的会话上下文属性。",
}


# 一个实例对应一种方言和一个连接，跨库切换时不共享对象名或函数重载。
class Catalog:
    def __init__(self, kind):
        self.kind = kind
        self.dialect = "postgres" if kind == "postgresql" else kind
        self.tables = defaultdict(list)
        self.functions = defaultdict(list)
        self.docs = {}
        self.schemas = set()
        self.default = "main" if kind == "duckdb" else "public"

    # 按参数列表和返回类型去重，保留同名函数的不同重载供菜单展示。
    def routine(self, name, args, ret):
        args = [str(a) for a in args]
        sig = (args, ret or "")
        if sig not in self.functions[name]:
            self.functions[name].append(sig)

    def columns(self, cursor):
        for schema, table, column in cursor:
            self.schemas.add(schema)
            self.tables[schema, table].append(column)

    # 只在加载目录时访问数据库。先收集表列，再把各库不同的函数目录整理成统一结构。
    def load(self, req):
        url, password = req["url"], req.get("password")
        if self.kind == "duckdb":
            import duckdb

            path = url[len("duckdb:") :] or ":memory:"
            path = path[2:] if path.startswith("///") else path
            with closing(
                duckdb.connect(os.path.expanduser(path), read_only=path != ":memory:")
            ) as db:
                self.columns(
                    db.execute(
                        "SELECT table_schema,table_name,column_name FROM information_schema.columns ORDER BY ordinal_position"
                    ).fetchall()
                )
                for (
                    name,
                    names,
                    types,
                    ret,
                    extra,
                    desc,
                    examples,
                    internal,
                ) in db.execute("""
                    SELECT function_name, parameters, parameter_types, return_type, varargs, description, examples, internal
                    FROM duckdb_functions() WHERE function_type IN ('scalar','aggregate','macro','table','table_macro')
                """).fetchall():
                    args = [
                        f"{a} {t or ''}".strip()
                        for a, t in zip(names or [], types or [])
                    ]
                    if extra:
                        args.append(extra + "...")
                    self.routine(name, args, ret)
                    doc = (HELP.get(name) if internal else None) or desc
                    if doc and examples and "示例" not in doc:
                        doc += "\n\n示例  " + examples[0]
                    if doc:
                        self.docs.setdefault(name, doc[:1200])
        elif self.kind == "postgresql":
            import psycopg

            with closing(
                psycopg.connect(
                    url,
                    connect_timeout=6,
                    **({"password": password} if password else {}),
                )
            ) as db:
                db.read_only = True
                with db.cursor() as cur:
                    self.default = cur.execute("SELECT current_schema()").fetchone()[0]
                    self.columns(
                        cur.execute(
                            "SELECT table_schema,table_name,column_name FROM information_schema.columns ORDER BY ordinal_position"
                        )
                    )
                    cur.execute("""
                        SELECT n.nspname,p.proname,pg_function_is_visible(p.oid),
                          ARRAY(SELECT concat_ws(' ',nullif(p.proargnames[i+1],''),format_type(p.proargtypes[i],null))
                                FROM generate_series(0,p.pronargs-1) i),
                          pg_get_function_result(p.oid), obj_description(p.oid,'pg_proc')
                        FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
                        WHERE has_schema_privilege(n.oid,'USAGE') AND has_function_privilege(p.oid,'EXECUTE')
                    """)
                    for schema, name, visible, args, ret, desc in cur:
                        doc = (
                            HELP.get(name) if schema == "pg_catalog" else None
                        ) or desc
                        if doc:
                            self.docs.setdefault(schema + "." + name, doc[:1200])
                            if visible:
                                self.docs.setdefault(name, doc[:1200])
                        self.routine(schema + "." + name, args, ret)
                        if visible:
                            self.routine(name, args, ret)
        elif self.kind == "oracle":
            import oracledb

            db = urlsplit(url)
            if not password and not db.password:
                raise ValueError("login")
            self.default = unquote(db.username).upper()
            with (
                oracledb.connect(
                    user=unquote(db.username),
                    password=password or unquote(db.password),
                    host=db.hostname,
                    port=db.port or 1521,
                    service_name=unquote(db.path[1:]),
                    tcp_connect_timeout=6,
                ) as conn,
                conn.cursor() as cur,
            ):
                cur.arraysize = 2000
                cur.execute("SET TRANSACTION READ ONLY")
                self.columns(
                    cur.execute(
                        "SELECT owner,table_name,column_name FROM all_tab_columns"
                    )
                )
                groups = {}
                cur.execute("""
                    SELECT owner,package_name,object_name,object_id,subprogram_id,position,
                           argument_name,in_out,coalesce(data_type,type_name),defaulted
                    FROM all_arguments WHERE data_level=0 ORDER BY object_id,subprogram_id,position
                """)
                for owner, pkg, name, oid, sub, pos, arg, mode, typ, default in cur:
                    key = (owner, pkg, name, oid, sub)
                    sig = groups.setdefault(key, [[], None])
                    if pos == 0:
                        sig[1] = typ
                    else:
                        label = f"{arg or 'arg' + str(pos)} {mode} {typ or ''}".strip()
                        sig[0].append(f"[{label}]" if default == "Y" else label)
                for (owner, pkg, name, _, _), (args, ret) in groups.items():
                    local = f"{pkg}.{name}" if pkg else name
                    self.routine(owner + "." + local, args, ret)
                    if owner in ("SYS", self.default):
                        self.routine(name if pkg == "STANDARD" else local, args, ret)
                    if owner == "SYS":
                        key = name if pkg == "STANDARD" else local
                        if key.lower() in HELP:
                            self.docs[key] = self.docs["SYS." + local] = HELP[
                                key.lower()
                            ]
                for name, args, ret in [
                    ("TO_CHAR", ["value", "[fmt]", "[nlsparam]"], "VARCHAR2"),
                    ("TO_DATE", ["char", "[fmt]", "[nlsparam]"], "DATE"),
                    ("NVL", ["expr1", "expr2"], ""),
                    ("NVL2", ["expr1", "expr2", "expr3"], ""),
                    ("COUNT", ["expr"], "NUMBER"),
                    ("SUM", ["expr"], "NUMBER"),
                ]:
                    if name not in self.functions:
                        self.routine(name, args, ret)
                        self.docs[name] = HELP[name.lower()]
        for sigs in self.functions.values():
            sigs.sort(key=lambda s: len(s[0]))

    # 未加引号的普通标识符按方言统一大小写，带引号的表名需要保留原拼写。
    def fold(self, s):
        return s.upper() if self.kind == "oracle" else s.lower()

    def cols(self, table, schema=""):
        return self.tables.get((schema or self.default, table)) or next(
            (
                cols
                for (s, t), cols in self.tables.items()
                if t == table and (not schema or schema == s)
            ),
            [],
        )

    # 从内向外遍历查询块，先计算子查询的输出列，再解析外层星号和别名。
    def scope(self, sql):
        tree = parse_one(sql, read=self.dialect, error_level=ErrorLevel.IGNORE)

        def resolve(table):
            def key(part):
                node = table.args.get(part)
                return (
                    ""
                    if node is None
                    else node.name
                    if node.args.get("quoted")
                    else self.fold(node.name)
                )

            return self.cols(key("this"), key("db"))

        outputs = {}
        ctes = []
        for scope in traverse_scope(tree):
            ctes = scope.cte_sources.keys()
            sources = {}
            for alias, (_, src) in scope.selected_sources.items():
                if isinstance(src, Scope):
                    cols = outputs.get(id(src), [])
                elif isinstance(src, exp.Table):
                    cols = resolve(src)
                else:
                    continue
                sources[self.fold(alias)] = cols
            if any(
                self.fold(col.name) == self.fold("__grip_cursor__")
                for col in scope.columns
            ):
                if scope.is_correlated_subquery and scope.parent:
                    for alias, (_, src) in scope.parent.selected_sources.items():
                        if isinstance(src, exp.Table):
                            sources.setdefault(self.fold(alias), resolve(src))
                return sources, scope.cte_sources.keys()
            projected = []
            for item in scope.expression.selects:
                if item.is_star:
                    for alias, cols in sources.items():
                        if (
                            not getattr(item, "table", None)
                            or self.fold(item.table) == alias
                        ):
                            projected.extend(cols)
                elif item.alias_or_name:
                    projected.append(self.fold(item.alias_or_name))
            outputs[id(scope)] = scope.outer_columns or projected
        return {}, ctes

    # 括号栈分别记录每层调用的参数位置，内层的逗号不应推进外层参数。
    def signature(self, left):
        stack = []
        left = re.sub(r'"(?:""|[^"])*"', "0", left)
        for m in re.finditer(r"([\w$#]+(?:\.[\w$#]+)*)\s*\(|[(),]", left):
            if m[0].endswith("("):
                stack.append([self.fold(m[1] or ""), 0])
            elif stack and m[0] == ")":
                stack.pop()
            elif stack:
                stack[-1][1] += 1
        for name, index in reversed(stack):
            sigs = self.functions.get(name)
            if sigs:
                args, ret = next((s for s in sigs if len(s[0]) > index), sigs[-1])
                return {
                    "name": name,
                    "args": args,
                    "ret": ret,
                    "index": index,
                    "count": len(sigs),
                    "doc": self.docs.get(name, ""),
                }

    # 将光标所在的半个单词替换为临时标记，便于解析器结合光标后的 FROM 子句确定列来源。
    def respond(self, req):
        before, after = req["before"], req["after"]
        left = mask(before)
        if left is None:
            return []
        left = left.rsplit(";", 1)[-1]
        if req.get("signature"):
            return self.signature(left)
        m = re.search(r"((?:[\w$#]+\.)*)([\w$#]*)$", left)
        qualifier, prefix = self.fold(m[1].rstrip(".")), self.fold(m[2])
        root = left[: m.start()]
        relation = bool(
            re.search(r"\b(from|join|update|into|table)\s*$", root, re.IGNORECASE)
        )
        items = {}

        def add(name, kind, detail="", suffix=""):
            if (
                len(items) < 500
                and self.fold(name).startswith(prefix)
                and name not in items
            ):
                item = {
                    "label": name,
                    "kind": kind,
                    "detail": detail,
                    "labelDetails": {"detail": suffix},
                }
                if kind in (5, 7, 9) and (
                    not re.fullmatch(r"[^\W\d][\w$#]*", name) or self.fold(name) != name
                ):
                    item["insertText"] = '"' + name.replace('"', '""') + '"'
                items[name] = item

        try:
            sources, ctes = self.scope(
                left[: m.start(2)]
                + "__grip_cursor__"
                + re.sub(r"^[\w$#]+", "", after.split(";")[0])
            )
        except (SqlglotError, ValueError, IndexError, RecursionError):
            sources, ctes = {}, []
        if not qualifier:
            for cte in ctes:
                add(cte, 7, "CTE")
        if not relation:
            for alias, cols in sources.items():
                if not qualifier or qualifier == alias:
                    for col in cols:
                        add(col, 5, alias)
            if qualifier and qualifier in sources:
                return list(items.values())[:500]
            if qualifier:
                schema, _, table = qualifier.rpartition(".")
                for col in self.cols(table, schema):
                    add(col, 5, qualifier)
            for full, sigs in self.functions.items():
                parent, _, name = full.rpartition(".")
                if len(items) >= 500:
                    break
                if parent != qualifier or not self.fold(name).startswith(prefix):
                    continue

                def suffix(args, ret):
                    return "(" + ", ".join(args) + ")" + (" → " + ret if ret else "")

                add(
                    name,
                    3,
                    "\n".join(full + suffix(*s) for s in sigs),
                    suffix(*sigs[0]),
                )
                if full in self.docs and name in items and items[name]["kind"] == 3:
                    items[name]["documentation"] = {
                        "kind": "plaintext",
                        "value": self.docs[full],
                    }
            if self.kind == "oracle":
                for full in self.functions:
                    if (
                        "." in full
                        and full.rpartition(".")[0].rpartition(".")[0] == qualifier
                    ):
                        add(full.rpartition(".")[0].rpartition(".")[2], 9, "PACKAGE")
        if not qualifier:
            for schema in sorted(self.schemas):
                add(schema, 9, "SCHEMA")
        for schema, table in self.tables:
            if len(items) >= 500:
                break
            if not qualifier or qualifier == schema:
                add(table, 7, schema)
        return list(items.values())[:500]


# Ignore punctuation in string values, quoted identifiers and comments.
TOKEN = re.compile(
    r"""--[^\n]*|/\*.*?(?:\*/|\Z)|'(?:''|[^'])*(?:'|\Z)|"(?:""|[^"])*(?:"|\Z)|(?P<tag>\$\w*\$).*?(?:(?P=tag)|\Z)""",
    re.DOTALL,
)


# 在分析逗号和括号之前屏蔽字符串与注释，避免引号内的标点改变参数位置。
def mask(text):
    for m in TOKEN.finditer(text):
        s = m[0]
        if m.end() == len(text) and (
            s.startswith("--")
            or (s.startswith("/*") and not s.endswith("*/"))
            or (s[0] in "'\"" and s.count(s[0]) % 2)
            or (m["tag"] and s.count(m["tag"]) < 2)
        ):
            return None
    return TOKEN.sub(
        lambda m: (
            m[0]
            if m[0].startswith('"')
            else (" " if m[0].startswith(("--", "/*")) else "0")
        ),
        text,
    )


# 进程可连续接收多次请求，逐次刷新输出缓冲，避免编辑器等待下一条消息才能读到结果。
if __name__ == "__main__":
    config = json.loads(sys.stdin.readline())
    catalog = Catalog(config["kind"])
    try:
        catalog.load(config)
    except Exception:  # noqa: BLE001 - Never expose connection strings in editor diagnostics.
        print(json.dumps({"failed": True}), flush=True)
        sys.exit(1)
    del config
    print(json.dumps({"ready": True}), flush=True)
    for line in sys.stdin:
        req = json.loads(line)
        try:
            result = catalog.respond(req)
        except (
            SqlglotError,
            ValueError,
            IndexError,
            KeyError,
            TypeError,
            RecursionError,
        ):
            result = []
        print(
            json.dumps({"id": req["id"], "result": result}, ensure_ascii=False),
            flush=True,
        )
