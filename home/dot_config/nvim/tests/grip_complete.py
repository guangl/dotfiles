# 在临时 DuckDB 文件上核对目录、列名和参数位置，其他方言通过构造函数签名检查匹配逻辑。
"""Run with ~/.local/share/nvim/sql-bind/bin/python -I -B tests/grip_complete.py."""

from pathlib import Path
from runpy import run_path
from tempfile import TemporaryDirectory

import duckdb

Catalog = run_path(
    str(Path(__file__).resolve().parents[1] / "scripts/grip_complete.py")
)["Catalog"]


def ask(sql, signature=False):
    before, after = sql.split("|")
    return catalog.respond({"before": before, "after": after, "signature": signature})


def labels(sql):
    return {item["label"] for item in ask(sql)}


with TemporaryDirectory(dir=Path.home() / ".codex/task-archives/projects") as folder:
    path = str(Path(folder) / "test.duckdb")
    with duckdb.connect(path) as db:
        db.execute("create table orders(order_id int, product varchar)")
        db.execute('create table "Odd Table" ("name here" varchar)')
    catalog = Catalog("duckdb")
    catalog.load({"url": "duckdb:" + path})
    assert labels("select o.| from orders o") == {"order_id", "product"}
    assert labels('select o.| from "Odd Table" o') == {"name here"}
    assert ask('select o.| from "Odd Table" o')[0]["insertText"] == '"name here"'
    assert "orders" in labels("select * from main.ord|")
    assert "recent" in labels("with recent as (select 1 as id) select * from rec|")
    assert labels(
        "with t as (select * from orders) select x.| from (select t.* from t) x"
    ) == {"order_id", "product"}
    assert labels("select * from orders o where exists(select 1 where o.|=0)") == {
        "order_id",
        "product",
    }
    assert not labels("select 'subs|")
    assert not labels("select /* subs|")
    item = next(x for x in ask("select subs|") if x["label"] == "substr")
    assert "截取字符串" in item["documentation"]["value"]
    assert "bcd" in ask("select substr(|)", True)["doc"]
    assert "BIGINT" in item["labelDetails"]["detail"] and "→ VARCHAR" in item["detail"]
    assert ask("select substr(concat('a,b','x'), |)", True)["index"] == 1
    assert ask("select substr('abc',1, |)", True)["args"][2] == "length BIGINT"
    assert not ask("select substr('a',2)|", True)
    for kind in ("postgresql", "oracle"):
        catalog = Catalog(kind)
        name = catalog.fold("example")
        catalog.routine(name, ["a", "b"], "INTEGER")
        assert ask("select example('x,y', |)", True)["name"] == name
        assert ask("select example('x,y', |)", True)["index"] == 1
        assert not labels("select * from ord|")
print("Grip completion OK")
