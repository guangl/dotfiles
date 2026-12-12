"""Run with ~/.local/share/nvim/sql-bind/bin/python -B tests/sql_bind.py."""
from pathlib import Path
from runpy import run_path
from unittest.mock import patch

driver = run_path(str(Path(__file__).resolve().parents[1] / "scripts/sql_bind.py"))
query = driver["query"]
req = dict(kind="oracle", url="oracle://demo@localhost:1521/service",
           sql="SELECT * FROM (SELECT :p1, :p2 FROM DUAL) AS _grip LIMIT 100 OFFSET 200",
           values=["O'Brien中文", None])
assert query(req) == {"prompt": True}
with patch("oracledb.connect") as connect:
    cursor = connect.return_value.__enter__.return_value.cursor.return_value.__enter__.return_value
    cursor.description = [("A",), ("B",)]
    cursor.fetchmany.return_value = [req["values"]]
    assert query(dict(req, password="dummy"))["rows"] == [req["values"]]
    assert connect.call_args.kwargs["service_name"] == "service"
    cursor.execute.assert_called_with(
        "SELECT * FROM (SELECT :p1, :p2 FROM DUAL) grip_result OFFSET 200 ROWS FETCH NEXT 100 ROWS ONLY",
        {"p1": "O'Brien中文", "p2": None},
    )
assert driver["oracle_sql"]("SELECT COUNT(*) AS _grip_count FROM (SELECT :p1 FROM DUAL) AS _grip") == (
    "SELECT COUNT(*) AS grip_count FROM (SELECT :p1 FROM DUAL) grip_result"
)
res = query(dict(kind="duckdb", url="duckdb::memory:", sql="SELECT $1, $2, $1",
                 values=["x'; SELECT 42; --", None]))
assert res["rows"] == [["x'; SELECT 42; --", None, "x'; SELECT 42; --"]]
print("OK")
