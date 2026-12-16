import argparse
import json
import logging
import os
import time
from datetime import datetime, timedelta, timezone

import psycopg
from aws_secrets import load_secrets_from_aws

logging.basicConfig(level=os.getenv("LOG_LEVEL", "INFO"))
logger = logging.getLogger("analyst-mirror-sync")

# Keep the reporting projection intentionally limited to the facts and dimensions used by Insights.
TABLES = {
    "markets": ("market_id", "market_symbol"),
    "stock_exchanges": ("exchange_id", "name", "market_id", "region", "currency"),
    "instruments": ("instrument_id", "exchange_id", "symbol", "asset_class", "currency", "company_id", "tradable"),
    "order_events": (
        "event_id", "account_id", "trade_date", "settlement_date", "amount", "instrument_id",
        "quantity", "side", "status", "order_id",
    ),
}
DELETE_ORDER = ("order_events", "instruments", "stock_exchanges", "markets")
ADVISORY_LOCK_KEY = 731942017
FETCH_BATCH_SIZE = 2000


def connection_kwargs(prefix: str) -> dict:
    return {
        "host": os.environ[f"{prefix}_HOST"],
        "port": int(os.getenv(f"{prefix}_PORT", "5432")),
        "dbname": os.environ[f"{prefix}_NAME"],
        "user": os.environ[f"{prefix}_USER"],
        "password": os.environ[f"{prefix}_PASSWORD"],
        "connect_timeout": 10,
    }


def copy_table(source, target, table_name: str) -> int:
    columns = TABLES[table_name]
    column_sql = ", ".join(columns)
    source_sql = f"SELECT {column_sql} FROM public.{table_name}"
    target_sql = f"COPY public.{table_name} ({column_sql}) FROM STDIN"
    copied = 0

    with source.cursor(name=f"mirror_{table_name}") as source_cursor:
        source_cursor.itersize = FETCH_BATCH_SIZE
        source_cursor.execute(source_sql)
        with target.cursor() as target_cursor:
            with target_cursor.copy(target_sql) as copy:
                while rows := source_cursor.fetchmany(FETCH_BATCH_SIZE):
                    for row in rows:
                        copy.write_row(row)
                        copied += 1
    return copied


def sync_once() -> dict[str, int]:
    row_counts: dict[str, int] = {}
    with psycopg.connect(**connection_kwargs("SOURCE_DB")) as source:
        source.execute("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        with psycopg.connect(**connection_kwargs("MIRROR_DB")) as target:
            with target.cursor() as cursor:
                cursor.execute("SELECT pg_try_advisory_xact_lock(%s)", (ADVISORY_LOCK_KEY,))
                if not cursor.fetchone()[0]:
                    raise RuntimeError("Another analyst mirror sync is already running")
                for table_name in DELETE_ORDER:
                    cursor.execute(f"DELETE FROM public.{table_name}")
                for table_name in TABLES:
                    row_counts[table_name] = copy_table(source, target, table_name)
                cursor.execute(
                    """
                    INSERT INTO public.analyst_sync_status (sync_id, last_successful_sync, row_counts)
                    VALUES (1, CURRENT_TIMESTAMP, %s::jsonb)
                    ON CONFLICT (sync_id) DO UPDATE
                    SET last_successful_sync = EXCLUDED.last_successful_sync,
                        row_counts = EXCLUDED.row_counts
                    """,
                    (json.dumps(row_counts),),
                )
            # The target context commits the replacement and sync marker as one transaction.
    return row_counts


def seconds_until_next_hour(now: datetime | None = None) -> float:
    now = now or datetime.now(timezone.utc)
    next_hour = now.replace(minute=0, second=0, microsecond=0) + timedelta(hours=1)
    return max(1.0, (next_hour - now).total_seconds())


def run_forever() -> None:
    while True:
        try:
            counts = sync_once()
            logger.info("Analyst mirror refresh completed: %s", json.dumps(counts, sort_keys=True))
        except Exception:
            logger.exception("Analyst mirror refresh failed; retaining the last committed snapshot")
        delay = seconds_until_next_hour()
        logger.info("Next analyst mirror refresh in %.0f seconds", delay)
        time.sleep(delay)


def healthcheck() -> int:
    try:
        with psycopg.connect(**connection_kwargs("MIRROR_DB")) as connection:
            result = connection.execute(
                "SELECT last_successful_sync >= CURRENT_TIMESTAMP - INTERVAL '2 hours' "
                "FROM public.analyst_sync_status WHERE sync_id = 1"
            ).fetchone()
        return 0 if result and result[0] else 1
    except Exception:
        logger.exception("Analyst mirror health check failed")
        return 1


def main() -> None:
    load_secrets_from_aws("ANALYST_SYNC_SECRETS_MANAGER_SECRET_NAME")
    parser = argparse.ArgumentParser()
    parser.add_argument("--once", action="store_true", help="Run a single refresh and exit")
    parser.add_argument("--healthcheck", action="store_true", help="Return success when the mirror is fresh")
    args = parser.parse_args()

    if args.healthcheck:
        raise SystemExit(healthcheck())
    if args.once:
        counts = sync_once()
        logger.info("Analyst mirror refresh completed: %s", json.dumps(counts, sort_keys=True))
        return
    run_forever()


if __name__ == "__main__":
    main()
