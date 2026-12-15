from datetime import datetime, timezone

import sync


class FakeSourceCursor:
    def __init__(self, rows):
        self.rows = list(rows)
        self.itersize = None
        self.query = None

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False

    def execute(self, query):
        self.query = query

    def fetchmany(self, size):
        batch, self.rows = self.rows[:size], self.rows[size:]
        return batch


class FakeSource:
    def __init__(self, rows):
        self.cursor_instance = FakeSourceCursor(rows)

    def cursor(self, name):
        assert name == "mirror_markets"
        return self.cursor_instance


class FakeCopy:
    def __init__(self):
        self.rows = []

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False

    def write_row(self, row):
        self.rows.append(row)


class FakeTargetCursor:
    def __init__(self):
        self.copy_instance = FakeCopy()
        self.query = None

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False

    def copy(self, query):
        self.query = query
        return self.copy_instance


class FakeTarget:
    def __init__(self):
        self.cursor_instance = FakeTargetCursor()

    def cursor(self):
        return self.cursor_instance


def test_copy_table_streams_rows_to_mirror():
    rows = [("market-1", "US"), ("market-2", "UK")]
    source = FakeSource(rows)
    target = FakeTarget()

    copied = sync.copy_table(source, target, "markets")

    assert copied == 2
    assert source.cursor_instance.query == "SELECT market_id, market_symbol FROM public.markets"
    assert target.cursor_instance.query == "COPY public.markets (market_id, market_symbol) FROM STDIN"
    assert target.cursor_instance.copy_instance.rows == rows


def test_hourly_schedule_uses_next_utc_hour():
    now = datetime(2026, 12, 14, 12, 34, 56, tzinfo=timezone.utc)
    assert sync.seconds_until_next_hour(now) == 25 * 60 + 4


def test_reporting_projection_includes_full_history_fact_and_required_dimensions():
    assert tuple(sync.TABLES) == ("markets", "stock_exchanges", "instruments", "order_events")
    assert "account_id" in sync.TABLES["order_events"]
    assert "trade_date" in sync.TABLES["order_events"]
    assert sync.DELETE_ORDER[0] == "order_events"
