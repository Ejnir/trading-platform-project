import base64
import io
import os
import uuid

import matplotlib.pyplot as plt
import pandas as pd
from fastapi import FastAPI, HTTPException, Query, Response
from sqlalchemy import URL, create_engine, text

app = FastAPI(title="nasduq-insights")

DB_URL = URL.create(
    drivername="postgresql+psycopg",
    username=os.getenv("ANALYTICS_DB_USER", "postgres"),
    password=os.getenv("ANALYTICS_DB_PASSWORD", ""),
    host=os.getenv("ANALYTICS_DB_HOST", "analyst-db"),
    port=int(os.getenv("ANALYTICS_DB_PORT", "5432")),
    database=os.getenv("ANALYTICS_DB_NAME", "nasduq_analytics"),
)
engine = create_engine(DB_URL, pool_pre_ping=True)
SUPPORTED_CURRENCIES = ("USD", "GBP", "INR")


# An empty list means no account filter: every account's orders are included.
def parse_account_ids(raw: str) -> list[str]:
    try:
        return [str(uuid.UUID(a)) for a in raw.split(",") if a]
    except ValueError:
        raise HTTPException(status_code=400, detail="Invalid accountIds")


def load_order_events(days: int, account_ids: list[str]) -> pd.DataFrame:
    query = text(
        """
        SELECT oe.trade_date, oe.status, oe.side, oe.quantity, oe.amount, i.symbol, i.currency
        FROM order_events oe
        JOIN instruments i ON i.instrument_id = oe.instrument_id
        WHERE oe.trade_date >= now() - make_interval(days => :days)
          AND (:all_accounts OR oe.account_id = ANY(CAST(:account_ids AS uuid[])))
        """
    )
    df = pd.read_sql(
        query, engine, params={"days": days, "account_ids": account_ids, "all_accounts": not account_ids}
    )
    df["amount"] = df["amount"].astype(float)
    return df


def load_buy_events(account_ids: list[str]) -> pd.DataFrame:
    # Not limited to a time window: whether a purchase is a first one depends on the full history.
    query = text(
        """
        SELECT oe.trade_date, oe.account_id, i.symbol
        FROM order_events oe
        JOIN instruments i ON i.instrument_id = oe.instrument_id
        WHERE oe.side = 'BUY'
          AND oe.status = 'FILLED'
          AND (:all_accounts OR oe.account_id = ANY(CAST(:account_ids AS uuid[])))
        """
    )
    return pd.read_sql(query, engine, params={"account_ids": account_ids, "all_accounts": not account_ids})


def load_trade_times(days: int, account_ids: list[str]) -> pd.DataFrame:
    query = text(
        """
        SELECT oe.trade_date, m.market_symbol
        FROM order_events oe
        JOIN instruments i ON i.instrument_id = oe.instrument_id
        JOIN stock_exchanges se ON se.exchange_id = i.exchange_id
        JOIN markets m ON m.market_id = se.market_id
        WHERE oe.trade_date >= now() - make_interval(days => :days)
          AND (:all_accounts OR oe.account_id = ANY(CAST(:account_ids AS uuid[])))
        """
    )
    return pd.read_sql(
        query, engine, params={"days": days, "account_ids": account_ids, "all_accounts": not account_ids}
    )


@app.get("/health")
def health():
    return {"status": "ok"}


def load_sync_metadata() -> dict:
    with engine.connect() as connection:
        row = connection.execute(
            text("SELECT last_successful_sync, row_counts FROM analyst_sync_status WHERE sync_id = 1")
        ).mappings().first()
    if row is None:
        return {"lastSuccessfulSync": None, "rowCounts": {}}
    return {
        "lastSuccessfulSync": row["last_successful_sync"].isoformat(),
        "rowCounts": row["row_counts"],
    }


@app.get("/insights/freshness")
def freshness():
    return load_sync_metadata()


@app.get("/insights/daily-volume")
def daily_volume(days: int = Query(30, ge=1, le=365), accountIds: str = Query(""), symbol: str = Query("")):
    """Chart-ready order counts and per-currency order amounts for the given accounts.

    `symbols` lists every symbol traded in the period; `symbol` optionally restricts the series to one of them.
    """
    df = load_order_events(days, parse_account_ids(accountIds))
    if df.empty:
        return {
            "labels": [],
            "orderCount": [],
            "amountsByCurrency": {currency: [] for currency in SUPPORTED_CURRENCIES},
            "symbols": [],
        }
    symbols = sorted(df["symbol"].unique().tolist())
    if symbol:
        df = df[df["symbol"] == symbol].copy()
    df["day"] = pd.to_datetime(df["trade_date"], utc=True).dt.tz_localize(None).dt.normalize()
    # One entry per calendar day so the chart's x-axis has evenly spaced daily units.
    today = pd.Timestamp.now(tz="UTC").tz_localize(None).normalize()
    labels = pd.date_range(today - pd.Timedelta(days=days), today)
    order_counts = df.groupby("day").size().reindex(labels, fill_value=0)
    amounts_by_currency = {currency: [0.0] * len(labels) for currency in SUPPORTED_CURRENCIES}
    for currency, currency_df in df.groupby("currency"):
        if currency not in amounts_by_currency:
            continue
        # Non-filled events may carry an estimated amount for display, not a realized cash/trade amount.
        realized = currency_df[currency_df["status"].isin(["FILLED", "PARTIALLY_FILLED"])]
        amounts = realized.groupby("day")["amount"].sum().reindex(labels, fill_value=0)
        amounts_by_currency[currency] = amounts.round(2).tolist()
    return {
        "labels": [d.date().isoformat() for d in labels],
        "orderCount": order_counts.astype(int).tolist(),
        "amountsByCurrency": amounts_by_currency,
        "symbols": symbols,
    }


def buyer_types_series(df: pd.DataFrame, days: int, symbol: str) -> dict:
    empty = {"labels": [], "newCustomers": [], "returningCustomers": [], "symbols": [], "buyers": 0, "newBuyers": 0}
    if df.empty:
        return empty
    df = df.assign(day=pd.to_datetime(df["trade_date"], utc=True).dt.tz_localize(None).dt.normalize())
    # A buyer is "new" on the day of their first-ever purchase of a stock, "returning" on any later day.
    df["first_day"] = df.groupby(["account_id", "symbol"])["day"].transform("min")
    today = pd.Timestamp.now(tz="UTC").tz_localize(None).normalize()
    start = today - pd.Timedelta(days=days)
    df = df[df["day"] >= start]
    if df.empty:
        return empty
    symbols = sorted(df["symbol"].unique().tolist())
    if symbol:
        df = df[df["symbol"] == symbol]
    # Distinct buyers over the whole period; new ones made their first-ever purchase of the stock within it.
    first_days = df.groupby(["account_id", "symbol"])["first_day"].first()
    buyers = len(first_days)
    new_buyers = int((first_days >= start).sum())
    # Each buyer counts once per stock per day, however many orders they placed.
    df = df.drop_duplicates(["day", "account_id", "symbol"])
    df = df.assign(is_new=df["day"] == df["first_day"])
    grouped = df.groupby("day")["is_new"].agg(newCustomers="sum", total="size")
    grouped["returningCustomers"] = grouped["total"] - grouped["newCustomers"]
    grouped = grouped.reindex(pd.date_range(start, today), fill_value=0)
    return {
        "labels": [d.date().isoformat() for d in grouped.index],
        "newCustomers": grouped["newCustomers"].astype(int).tolist(),
        "returningCustomers": grouped["returningCustomers"].astype(int).tolist(),
        "symbols": symbols,
        "buyers": buyers,
        "newBuyers": new_buyers,
    }


@app.get("/insights/buyer-types")
def buyer_types(days: int = Query(30, ge=1, le=365), accountIds: str = Query(""), symbol: str = Query("")):
    """Daily count of first-time (new) vs returning buyers, considering filled BUY orders only.

    With `symbol`, buyers are accounts buying that stock. Without it, each account/stock pair counts separately,
    so an account's first purchase of each different stock counts as a new buyer.
    """
    return buyer_types_series(load_buy_events(parse_account_ids(accountIds)), days, symbol)


@app.get("/insights/trading-hours")
def trading_hours(days: int = Query(30, ge=1, le=365), accountIds: str = Query(""), market: str = Query("")):
    """Order events per hour of day (UTC) in the period, optionally for a single market.

    `markets` lists every market with orders in the period; `market` optionally restricts the series to one of them.
    """
    df = load_trade_times(days, parse_account_ids(accountIds))
    if df.empty:
        return {"labels": [], "orderCount": [], "markets": []}
    markets = sorted(df["market_symbol"].unique().tolist())
    if market:
        df = df[df["market_symbol"] == market]
    hours = pd.to_datetime(df["trade_date"], utc=True).dt.hour
    counts = hours.value_counts().reindex(range(24), fill_value=0)
    return {
        "labels": [f"{h:02d}:00" for h in counts.index],
        "orderCount": counts.astype(int).tolist(),
        "markets": markets,
    }


@app.get("/insights/daily-volume.png")
def daily_volume_png(days: int = Query(30, ge=1, le=365), accountIds: str = Query("")):
    """Same data rendered with matplotlib, for when a static image is preferred."""
    data = daily_volume(days, accountIds, "")
    fig, ax = plt.subplots(figsize=(8, 4))
    for currency, amounts in sorted(data["amountsByCurrency"].items()):
        ax.plot(data["labels"], amounts, label=currency)
    ax.set_title(f"Daily order amount by currency (last {days} days)")
    ax.set_ylabel("Amount in listed currency")
    if data["amountsByCurrency"]:
        ax.legend(title="Currency")
    ax.tick_params(axis="x", rotation=45)
    fig.tight_layout()
    buf = io.BytesIO()
    fig.savefig(buf, format="png")
    plt.close(fig)
    return Response(content=buf.getvalue(), media_type="image/png")
