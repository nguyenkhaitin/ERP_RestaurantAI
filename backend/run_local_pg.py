"""
Khởi chạy PostgreSQL cục bộ (không cần Docker Desktop) thông qua gói Python `pgserver`.

Usage:
    .\.venv\Scripts\python.exe backend\run_local_pg.py
"""

import os
import signal
import subprocess
import sys
import time
from pathlib import Path

import pgserver
import psycopg2

ROOT_DIR = Path(__file__).resolve().parent.parent
PG_DATA = ROOT_DIR / ".pgdata"
SCHEMA_FILE = Path(__file__).resolve().parent / "schema.sql"
PG_BIN = Path(pgserver.__file__).resolve().parent / "pginstall" / "bin"

DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
DB_PORT = int(os.getenv("DB_PORT", "5433"))
DB_NAME = os.getenv("DB_NAME", "postgres")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.getenv("DB_PASSWORD", "123")


def init_cluster_if_needed() -> None:
    if (PG_DATA / "PG_VERSION").exists():
        print(f"[PG] Using existing data directory: {PG_DATA}")
        return

    PG_DATA.mkdir(parents=True, exist_ok=True)
    initdb = PG_BIN / "initdb.exe"
    if not initdb.exists():
        initdb = PG_BIN / "initdb"

    print(f"[PG] Initializing cluster in {PG_DATA} ...")
    subprocess.run(
        [
            str(initdb),
            "-D", str(PG_DATA),
            "-U", DB_USER,
            "-E", "UTF8",
            "--no-locale",
            "-A", "trust",
        ],
        check=True,
    )

    conf_path = PG_DATA / "postgresql.conf"
    conf_text = conf_path.read_text(encoding="utf-8")
    conf_text += f"\n# Local ERP RestaurantAI settings\nlisten_addresses = '{DB_HOST}'\nport = {DB_PORT}\n"
    conf_path.write_text(conf_text, encoding="utf-8")
    print(f"[PG] Configured listen_addresses={DB_HOST}, port={DB_PORT}")


def wait_and_bootstrap() -> None:
    conn = None
    for attempt in range(30):
        try:
            conn = psycopg2.connect(
                host=DB_HOST,
                port=DB_PORT,
                dbname=DB_NAME,
                user=DB_USER,
                password=DB_PASSWORD,
                connect_timeout=2,
            )
            break
        except Exception:
            time.sleep(0.5)

    if conn is None:
        raise RuntimeError(f"PostgreSQL did not become ready on {DB_HOST}:{DB_PORT}")

    conn.autocommit = True
    try:
        with conn.cursor() as cur:
            safe_pw = DB_PASSWORD.replace("'", "''")
            cur.execute(f"ALTER USER {DB_USER} WITH PASSWORD '{safe_pw}'")
            cur.execute("SELECT to_regclass('public.nhan_vien')")
            exists = cur.fetchone()[0] is not None
            if not exists:
                print(f"[PG] Loading schema & seed data from {SCHEMA_FILE} ...")
                sql = SCHEMA_FILE.read_text(encoding="utf-8")
                cur.execute(sql)
                print("[PG] Schema & seed data loaded successfully!")
            else:
                print("[PG] Schema already initialized (table nhan_vien exists).")
    finally:
        conn.close()


def main() -> None:
    init_cluster_if_needed()

    postgres_bin = PG_BIN / "postgres.exe"
    if not postgres_bin.exists():
        postgres_bin = PG_BIN / "postgres"

    print(f"[PG] Starting PostgreSQL on {DB_HOST}:{DB_PORT} ...")
    proc = subprocess.Popen(
        [
            str(postgres_bin),
            "-D", str(PG_DATA),
            "-h", DB_HOST,
            "-p", str(DB_PORT),
        ]
    )

    def _shutdown(signum, frame):
        print("\n[PG] Stopping PostgreSQL ...")
        proc.terminate()
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
        sys.exit(0)

    signal.signal(signal.SIGINT, _shutdown)
    signal.signal(signal.SIGTERM, _shutdown)

    try:
        wait_and_bootstrap()
        print(f"[PG] READY at postgresql://{DB_USER}:***@{DB_HOST}:{DB_PORT}/{DB_NAME}", flush=True)
        proc.wait()
    except Exception as exc:
        print(f"[PG] ERROR: {exc}", flush=True)
        proc.terminate()
        proc.wait(timeout=5)
        sys.exit(1)


if __name__ == "__main__":
    main()
