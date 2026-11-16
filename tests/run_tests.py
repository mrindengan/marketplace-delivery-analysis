"""Run the zero-row SQL tests in tests/ (M-65).

Each tests/t*.sql file is one query that returns only the failing rows.
0 rows = PASS. A failure prints the row count and up to 10 of the rows.
The connection is made the same way as check_connection.py, which reads
the .env file in the project root (the file is never committed).

Run from the project folder, using the project's virtual environment:
    .venv\\Scripts\\python.exe tests\\run_tests.py

Optional: pass another folder of t*.sql files (used for the can-it-fail check):
    .venv\\Scripts\\python.exe tests\\run_tests.py <folder>

Exit code 0 only if every test passes.
"""

import sys
from pathlib import Path

import psycopg2

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from check_connection import load_env  # noqa: E402  (same .env reader as check_connection.py)

SHOW_ROWS = 10


def main() -> int:
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent
    files = sorted(folder.glob("t*.sql"))
    if not files:
        print(f"No t*.sql files in {folder}")
        return 1

    env_path = ROOT / ".env"
    if not env_path.exists():
        raise SystemExit("No .env file found. Copy .env.example to .env and fill in PGPASSWORD.")
    cfg = load_env(env_path)

    conn = psycopg2.connect(
        host=cfg["PGHOST"],
        port=cfg["PGPORT"],
        dbname=cfg["PGDATABASE"],
        user=cfg["PGUSER"],
        password=cfg["PGPASSWORD"],
    )
    # Each test is one read-only statement, so no transaction is needed.
    conn.autocommit = True

    passed = 0
    failed = 0
    for path in files:
        name = path.stem
        try:
            with conn.cursor() as cur:
                cur.execute(path.read_text(encoding="utf-8"))
                columns = [col.name for col in cur.description] if cur.description else []
                rows = cur.fetchall()
        except psycopg2.Error as exc:
            failed += 1
            print(f"FAIL {name} (SQL error: {str(exc).strip()})")
            continue

        if not rows:
            passed += 1
            print(f"PASS {name}")
            continue

        failed += 1
        print(f"FAIL {name} ({len(rows)} rows)")
        print("    " + " | ".join(columns))
        for row in rows[:SHOW_ROWS]:
            print("    " + " | ".join(str(value) for value in row))
        if len(rows) > SHOW_ROWS:
            print(f"    ... {len(rows) - SHOW_ROWS} more rows")

    conn.close()
    print(f"{passed} passed, {failed} failed")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
