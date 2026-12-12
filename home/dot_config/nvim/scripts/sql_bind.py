# 每个进程只执行一次请求。连接信息和绑定值随标准输入传递，标准输出保留给调用方解析 JSON。
"""One query per process. Connection details and values arrive only on stdin."""
import json
import os
import re
import sys
from contextlib import closing
from urllib.parse import unquote, urlsplit


# 将 Grip 自动生成的计数、别名和分页外层语句改写为 Oracle 可接受的形式。
def oracle_sql(sql):
    # Grip wraps raw queries for pagination and counting.
    sql = re.sub(r"^SELECT COUNT\(\*\) AS _grip_count FROM ", "SELECT COUNT(*) AS grip_count FROM ", sql)
    if sql.startswith(("SELECT * FROM (", "SELECT COUNT(*) AS grip_count FROM (")):
        base, wrapper, tail = sql.rpartition(") AS _grip")
        if wrapper:
            sql = base + ") grip_result" + tail
    match = re.search(r" LIMIT (\d+)(?: OFFSET (\d+))?$", sql)
    if match:
        sql = sql[:match.start()] + f" OFFSET {int(match[2] or 0)} ROWS FETCH NEXT {int(match[1])} ROWS ONLY"
    return sql


# 各驱动使用不同的占位符规则，参数值始终独立交给驱动绑定，避免自行拼接 SQL。
def query(req):
    kind, url, sql, args = (req[k] for k in ("kind", "url", "sql", "values"))
    password = req.get("password")
    if kind == "duckdb":
        import duckdb
        path = url[len("duckdb:"):] or ":memory:"
        if path.startswith("///"):
            path = path[2:]
        conn = duckdb.connect(os.path.expanduser(path), read_only=path != ":memory:")
        with closing(conn):
            statements = conn.extract_statements(sql)
            if len(statements) != 1:
                raise ValueError("仅支持单条查询")
            if req.get("workspace") and statements[0].type not in (duckdb.StatementType.SELECT, duckdb.StatementType.EXPLAIN):
                raise ValueError("只读工作区仅支持查询和执行计划")
            return rows(conn.execute(sql, args), plan=statements[0].type == duckdb.StatementType.EXPLAIN,
                        catalog=req.get("catalog"))
    if kind == "postgresql":
        import psycopg
        try:
            conn = psycopg.connect(url, cursor_factory=psycopg.RawCursor, connect_timeout=8,
                                   **({"password": password} if password else {}))
        except psycopg.OperationalError as exc:
            if not password and "no password supplied" in str(exc):
                return {"prompt": True}
            raise
        with closing(conn), conn.cursor() as cursor:
            conn.read_only = True
            cursor.execute(sql, args)
            return rows(cursor)
    if kind == "oracle":
        import oracledb
        db = urlsplit(url)
        if not db.username or not db.hostname or not db.path.strip("/"):
            raise ValueError("需要 oracle://用户名@主机:1521/服务名")
        if not password and not db.password:
            return {"prompt": True}
        with oracledb.connect(user=unquote(db.username), password=password or unquote(db.password),
                              host=db.hostname, port=db.port or 1521, service_name=unquote(db.path[1:]),
                              tcp_connect_timeout=8) as conn, conn.cursor() as cursor:
            cursor.execute("SET TRANSACTION READ ONLY")
            cursor.execute(oracle_sql(sql), {f"p{i}": x for i, x in enumerate(args, 1)})
            return rows(cursor)
    raise ValueError("未知数据库类型")


# 普通查询多读一行以判断是否截断。目录读取需要完整列表，执行计划则保留原有换行。
def rows(cursor, plan=False, catalog=False):
    columns = [col[0] for col in cursor.description]
    data = cursor.fetchall() if catalog else cursor.fetchmany(201)
    def display(value):
        if value is None:
            return None
        if hasattr(value, "read"):
            value = value.read()
        if plan:
            return str(value)
        return str(value).replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
    return {"columns": columns, "rows": [[display(v) for v in row] for row in (data if catalog else data[:200])],
            "truncated": not catalog and len(data) > 200}


# 驱动错误转换成 JSON 返回，调用方可在同一入口处理执行失败和成功结果。
if __name__ == "__main__":
    try:
        result = query(json.load(sys.stdin))
    except Exception as error:
        result = {"error": str(error).splitlines()[0] if str(error) else type(error).__name__}
    print(json.dumps(result, ensure_ascii=False))
