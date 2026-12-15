import uuid
from datetime import timedelta

import pandas as pd
import pytest
from fastapi.testclient import TestClient

import insights

client = TestClient(insights.app)

A, B = str(uuid.uuid4()), str(uuid.uuid4())


def days_ago(n: int, hour: int = 12) -> pd.Timestamp:
    today = pd.Timestamp.now(tz="UTC").normalize()
    return today - timedelta(days=n) + timedelta(hours=hour)


def label(n: int) -> str:
    return days_ago(n).date().isoformat()


def series_by_label(body: dict, key: str) -> dict:
    return dict(zip(body["labels"], body[key]))


def buys(*rows) -> pd.DataFrame:
    return pd.DataFrame(rows, columns=["trade_date", "account_id", "symbol"])


def orders(*rows) -> pd.DataFrame:
    return pd.DataFrame(rows, columns=["trade_date", "status", "side", "quantity", "amount", "symbol", "currency"])


def trades(*rows) -> pd.DataFrame:
    return pd.DataFrame(rows, columns=["trade_date", "market_symbol"])


class TestParseAccountIds:
    def test_empty_means_no_filter(self):
        assert insights.parse_account_ids("") == []

    def test_valid_ids(self):
        assert insights.parse_account_ids(f"{A},{B}") == [A, B]

    def test_invalid_id_is_rejected_with_400(self):
        response = client.get("/insights/buyer-types", params={"accountIds": "not-a-uuid"})
        assert response.status_code == 400


class TestAccountFilter:
    @pytest.mark.parametrize(
        "loader, args",
        [
            (insights.load_order_events, (7,)),
            (insights.load_buy_events, ()),
            (insights.load_trade_times, (7,)),
        ],
    )
    def test_no_account_ids_queries_every_account(self, monkeypatch, loader, args):
        captured = {}

        def fake_read_sql(query, engine, params):
            captured.update(params)
            return pd.DataFrame({"amount": []})

        monkeypatch.setattr(insights.pd, "read_sql", fake_read_sql)
        loader(*args, [])
        assert captured["all_accounts"] is True

        loader(*args, [A])
        assert captured["all_accounts"] is False
        assert captured["account_ids"] == [A]


class TestBuyerTypes:
    def test_first_purchase_is_new_and_later_ones_are_returning(self):
        df = buys((days_ago(3), A, "AAPL"), (days_ago(1), A, "AAPL"))
        body = insights.buyer_types_series(df, 7, "")
        assert series_by_label(body, "newCustomers")[label(3)] == 1
        assert series_by_label(body, "returningCustomers")[label(3)] == 0
        assert series_by_label(body, "newCustomers")[label(1)] == 0
        assert series_by_label(body, "returningCustomers")[label(1)] == 1

    def test_new_and_returning_stack_on_the_same_day(self):
        df = buys((days_ago(4), A, "AAPL"), (days_ago(2), A, "AAPL"), (days_ago(2), B, "AAPL"))
        body = insights.buyer_types_series(df, 7, "")
        assert series_by_label(body, "newCustomers")[label(2)] == 1
        assert series_by_label(body, "returningCustomers")[label(2)] == 1

    def test_several_orders_by_one_buyer_on_a_day_count_once(self):
        df = buys((days_ago(2, 9), A, "AAPL"), (days_ago(2, 15), A, "AAPL"))
        body = insights.buyer_types_series(df, 7, "")
        assert series_by_label(body, "newCustomers")[label(2)] == 1
        assert sum(body["returningCustomers"]) == 0

    def test_each_stock_has_its_own_first_purchase(self):
        df = buys((days_ago(3), A, "AAPL"), (days_ago(1), A, "HSBA"))
        body = insights.buyer_types_series(df, 7, "")
        assert series_by_label(body, "newCustomers")[label(1)] == 1
        assert body["symbols"] == ["AAPL", "HSBA"]

    def test_purchase_before_the_window_makes_in_window_buys_returning(self):
        df = buys((days_ago(20), A, "AAPL"), (days_ago(2), A, "AAPL"))
        body = insights.buyer_types_series(df, 7, "")
        assert sum(body["newCustomers"]) == 0
        assert series_by_label(body, "returningCustomers")[label(2)] == 1

    def test_symbol_filter_limits_series_but_not_symbol_list(self):
        df = buys((days_ago(2), A, "AAPL"), (days_ago(2), B, "HSBA"))
        body = insights.buyer_types_series(df, 7, "HSBA")
        assert sum(body["newCustomers"]) == 1
        assert body["symbols"] == ["AAPL", "HSBA"]

    def test_distinct_buyer_totals_count_each_buyer_once(self):
        df = buys((days_ago(20), A, "AAPL"), (days_ago(3), A, "AAPL"), (days_ago(2), A, "AAPL"),
                  (days_ago(3), B, "AAPL"), (days_ago(2), B, "AAPL"), (days_ago(2), B, "HSBA"))
        body = insights.buyer_types_series(df, 7, "AAPL")
        assert (body["buyers"], body["newBuyers"]) == (2, 1)
        body = insights.buyer_types_series(df, 7, "")
        assert (body["buyers"], body["newBuyers"]) == (3, 2)

    def test_every_day_in_the_window_has_an_entry(self):
        body = insights.buyer_types_series(buys((days_ago(1), A, "AAPL")), 7, "")
        assert len(body["labels"]) == 8
        assert body["labels"][-1] == pd.Timestamp.now(tz="UTC").date().isoformat()

    def test_empty_when_nothing_in_window(self):
        empty = {"labels": [], "newCustomers": [], "returningCustomers": [], "symbols": [], "buyers": 0, "newBuyers": 0}
        assert insights.buyer_types_series(buys(), 7, "") == empty
        assert insights.buyer_types_series(buys((days_ago(30), A, "AAPL")), 7, "") == empty

    def test_endpoint_uses_buy_events(self, monkeypatch):
        monkeypatch.setattr(insights, "load_buy_events", lambda ids: buys((days_ago(1), A, "AAPL")))
        response = client.get("/insights/buyer-types", params={"days": 7})
        assert response.status_code == 200
        assert sum(response.json()["newCustomers"]) == 1


class TestDailyVolume:
    def test_counts_and_sums_per_day_with_zero_filled_gaps(self, monkeypatch):
        df = orders(
            (days_ago(2, 9), "FILLED", "BUY", 1, 100.0, "AAPL", "USD"),
            (days_ago(2, 15), "FILLED", "SELL", 1, 50.5, "HSBA", "GBP"),
        )
        monkeypatch.setattr(insights, "load_order_events", lambda days, ids: df)
        body = client.get("/insights/daily-volume", params={"days": 5}).json()
        assert len(body["labels"]) == 6
        assert series_by_label(body, "orderCount")[label(2)] == 2
        assert dict(zip(body["labels"], body["amountsByCurrency"]["USD"]))[label(2)] == 100.0
        assert dict(zip(body["labels"], body["amountsByCurrency"]["GBP"]))[label(2)] == 50.5
        assert body["amountsByCurrency"]["INR"] == [0.0] * len(body["labels"])
        assert series_by_label(body, "orderCount")[label(1)] == 0
        assert body["symbols"] == ["AAPL", "HSBA"]

    def test_non_filled_event_amounts_are_not_counted_as_trading_volume(self, monkeypatch):
        df = orders(
            (days_ago(1, 9), "FILLED", "BUY", 1, 100.0, "AAPL", "USD"),
            (days_ago(1, 10), "USER_CANCELLED", "BUY", 2, 200.0, "AAPL", "USD"),
            (days_ago(1, 11), "REJECTED", "BUY", 3, 300.0, "AAPL", "USD"),
        )
        monkeypatch.setattr(insights, "load_order_events", lambda days, ids: df)

        body = client.get("/insights/daily-volume", params={"days": 5}).json()

        assert series_by_label(body, "orderCount")[label(1)] == 3
        assert sum(body["amountsByCurrency"]["USD"]) == 100.0

    def test_symbol_filter(self, monkeypatch):
        df = orders(
            (days_ago(1), "FILLED", "BUY", 1, 100.0, "AAPL", "USD"),
            (days_ago(1), "FILLED", "BUY", 1, 7.0, "HSBA", "GBP"),
        )
        monkeypatch.setattr(insights, "load_order_events", lambda days, ids: df)
        body = client.get("/insights/daily-volume", params={"days": 5, "symbol": "HSBA"}).json()
        assert sum(body["orderCount"]) == 1
        assert sum(body["amountsByCurrency"]["GBP"]) == 7.0
        assert sum(body["amountsByCurrency"]["USD"]) == 0
        assert sum(body["amountsByCurrency"]["INR"]) == 0
        assert body["symbols"] == ["AAPL", "HSBA"]

    def test_empty(self, monkeypatch):
        monkeypatch.setattr(insights, "load_order_events", lambda days, ids: orders())
        body = client.get("/insights/daily-volume").json()
        assert body == {
            "labels": [],
            "orderCount": [],
            "amountsByCurrency": {"USD": [], "GBP": [], "INR": []},
            "symbols": [],
        }

    @pytest.mark.parametrize("days", [0, 366])
    def test_days_out_of_range_is_rejected(self, days):
        assert client.get("/insights/daily-volume", params={"days": days}).status_code == 422

    def test_png_endpoint_returns_an_image(self, monkeypatch):
        df = orders((days_ago(1), "FILLED", "BUY", 1, 100.0, "AAPL", "USD"))
        monkeypatch.setattr(insights, "load_order_events", lambda days, ids: df)
        response = client.get("/insights/daily-volume.png", params={"days": 3})
        assert response.status_code == 200
        assert response.headers["content-type"] == "image/png"
        assert response.content.startswith(b"\x89PNG")


class TestTradingHours:
    def test_buckets_orders_into_24_utc_hours(self, monkeypatch):
        df = trades((days_ago(1, 9), "US"), (days_ago(2, 9), "UK"), (days_ago(2, 14), "US"))
        monkeypatch.setattr(insights, "load_trade_times", lambda days, ids: df)
        body = client.get("/insights/trading-hours", params={"days": 7}).json()
        assert body["labels"][0] == "00:00" and body["labels"][-1] == "23:00"
        assert len(body["orderCount"]) == 24
        assert body["orderCount"][9] == 2
        assert body["orderCount"][14] == 1
        assert sum(body["orderCount"]) == 3
        assert body["markets"] == ["UK", "US"]

    def test_market_filter_limits_counts_but_not_market_list(self, monkeypatch):
        df = trades((days_ago(1, 9), "US"), (days_ago(2, 9), "UK"), (days_ago(2, 14), "US"))
        monkeypatch.setattr(insights, "load_trade_times", lambda days, ids: df)
        body = client.get("/insights/trading-hours", params={"market": "UK"}).json()
        assert sum(body["orderCount"]) == 1
        assert body["orderCount"][9] == 1
        assert body["markets"] == ["UK", "US"]

    def test_unknown_market_gives_all_zero_counts(self, monkeypatch):
        monkeypatch.setattr(insights, "load_trade_times", lambda days, ids: trades((days_ago(1), "US")))
        body = client.get("/insights/trading-hours", params={"market": "IN"}).json()
        assert sum(body["orderCount"]) == 0
        assert len(body["labels"]) == 24

    def test_empty(self, monkeypatch):
        monkeypatch.setattr(insights, "load_trade_times", lambda days, ids: trades())
        body = client.get("/insights/trading-hours").json()
        assert body == {"labels": [], "orderCount": [], "markets": []}


def test_health():
    assert client.get("/health").json() == {"status": "ok"}


def test_freshness_returns_mirror_sync_metadata(monkeypatch):
    metadata = {"lastSuccessfulSync": "2026-12-14T12:00:00+00:00", "rowCounts": {"order_events": 10}}
    monkeypatch.setattr(insights, "load_sync_metadata", lambda: metadata)

    response = client.get("/insights/freshness")

    assert response.status_code == 200
    assert response.json() == metadata
