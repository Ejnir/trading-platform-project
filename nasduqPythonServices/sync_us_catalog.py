"""Import Fauxnance's active US, Indian, FX, and crypto symbol registries into PostgreSQL."""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid
from dataclasses import dataclass
from typing import Any

SYMBOLS_PATH = "/v1/symbols"
PAGE_SIZE = 200
SYNC_MARKETS = (("US", "equity"), ("US", "etf"), ("IN", "equity"), ("FX", "fx"), ("CRYPTO", "crypto"))
SUPPORTED_CURRENCIES = {"USD", "GBP", "INR"}
MARKET_CURRENCIES = {"US": {"USD"}, "IN": {"INR"}, "FX": SUPPORTED_CURRENCIES, "CRYPTO": SUPPORTED_CURRENCIES}
ASSET_CLASS_BY_TYPE = {"equity": "EQUITY", "etf": "ETF", "fx": "FX", "crypto": "CRYPTO"}
EXCHANGE_ALIASES = {
    "nasdaq": "NASDAQ",
    "nasdaqgm": "NASDAQ",
    "nasdaqgs": "NASDAQ",
    "nasdaqcm": "NASDAQ",
    "nasdaq global market": "NASDAQ",
    "nasdaq global select market": "NASDAQ",
    "nasdaq capital market": "NASDAQ",
}


@dataclass(frozen=True)
class Listing:
    symbol: str
    name: str
    asset_class: str
    exchange: str
    currency: str
    active: bool
    market: str


def fetch_symbols(api_url: str, api_key: str, market: str, instrument_type: str) -> list[Listing]:
    """Fetch all cursor-paginated listings for a market and instrument type."""
    listings: list[Listing] = []
    skipped_currency = 0
    cursor: str | None = None
    seen_cursors: set[str] = set()

    while True:
        params = {"market": market, "type": instrument_type, "limit": str(PAGE_SIZE)}
        if cursor:
            if cursor in seen_cursors:
                raise ValueError("Symbol API repeated a pagination cursor")
            seen_cursors.add(cursor)
            params["cursor"] = cursor

        url = f"{api_url.rstrip('/')}{SYMBOLS_PATH}?{urllib.parse.urlencode(params)}"
        request = urllib.request.Request(url, headers={"X-Api-Key": api_key, "Accept": "application/json"})
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                payload = json.load(response)
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            raise RuntimeError(f"Symbol API request failed ({type(exc).__name__})") from None

        data = payload.get("data") if isinstance(payload, dict) else None
        rows = data.get("symbols") if isinstance(data, dict) else None
        if not isinstance(rows, list):
            raise ValueError("Symbol API response is missing data.symbols")

        for row in rows:
            listing = parse_listing(row, market, instrument_type)
            if listing is None:
                skipped_currency += 1
            else:
                listings.append(listing)

        next_cursor = data.get("cursor")
        if next_cursor is None:
            break
        if not isinstance(next_cursor, str) or not next_cursor:
            raise ValueError("Symbol API returned an invalid pagination cursor")
        cursor = next_cursor

    if skipped_currency:
        print(f"Skipped {skipped_currency} {market} {instrument_type} listing(s) with unsupported currency.")
    return listings


def parse_listing(row: Any, requested_market: str, requested_type: str) -> Listing | None:
    if not isinstance(row, dict):
        raise ValueError("Symbol API returned a malformed listing")

    symbol = row.get("symbol")
    name = row.get("name")
    exchange = row.get("exchange")
    currency = row.get("currency")
    listing_type = row.get("type")
    market = row.get("market")
    active = row.get("active")
    if not all(isinstance(value, str) and value.strip() for value in (symbol, name, exchange, currency)):
        raise ValueError("Symbol API listing is missing a required text field")
    if market != requested_market or listing_type != requested_type or not isinstance(active, bool):
        raise ValueError(f"Unexpected market, type, or active status for listing {symbol!r}")
    if currency not in MARKET_CURRENCIES[requested_market]:
        return None

    return Listing(
        symbol=symbol.strip(),
        name=name.strip(),
        asset_class=ASSET_CLASS_BY_TYPE[listing_type],
        exchange=EXCHANGE_ALIASES.get(exchange.strip().casefold(), exchange.strip()),
        currency=currency,
        active=active,
        market=market,
    )


def sync_listings(connection: Any, listings: list[Listing]) -> tuple[int, int]:
    """Upsert catalog rows and deactivate only synchronized market/type groups."""
    unique_listings = {(row.market, row.exchange, row.symbol): row for row in listings}
    if len(unique_listings) != len(listings):
        raise ValueError("Symbol API returned duplicate market/exchange/symbol pairs")

    with connection.transaction():
        with connection.cursor() as cursor:
            cursor.execute("CREATE TEMP TABLE catalog_sync_symbols (exchange_id UUID, symbol VARCHAR, PRIMARY KEY (exchange_id, symbol)) ON COMMIT DROP")
            market_ids: dict[str, Any] = {}
            companies_by_market: dict[str, dict[str, Any]] = {}
            exchanges_by_market: dict[str, dict[str, Any]] = {}

            for market in sorted({row.market for row in unique_listings.values()}):
                cursor.execute("SELECT market_id FROM markets WHERE market_symbol = %s ORDER BY market_id LIMIT 1", (market,))
                market_row = cursor.fetchone()
                if market_row is None:
                    market_id = uuid.uuid4()
                    cursor.execute("INSERT INTO markets (market_id, market_symbol) VALUES (%s, %s)", (market_id, market))
                else:
                    market_id = market_row[0]
                market_ids[market] = market_id
                cursor.execute("SELECT company_id, name FROM companies WHERE market_id = %s", (market_id,))
                companies_by_market[market] = {name: company_id for company_id, name in cursor.fetchall()}
                cursor.execute("SELECT exchange_id, name FROM stock_exchanges WHERE market_id = %s", (market_id,))
                exchanges_by_market[market] = {name: exchange_id for exchange_id, name in cursor.fetchall()}

            for listing in unique_listings.values():
                market_id = market_ids[listing.market]
                companies = companies_by_market[listing.market]
                exchanges = exchanges_by_market[listing.market]
                exchange_id = exchanges.get(listing.exchange)
                if exchange_id is None:
                    exchange_id = uuid.uuid4()
                    cursor.execute(
                        "INSERT INTO stock_exchanges (exchange_id, name, market_id, region, currency) "
                        "VALUES (%s, %s, %s, %s, %s)",
                        (exchange_id, listing.exchange, market_id, listing.market, listing.currency),
                    )
                    exchanges[listing.exchange] = exchange_id

                company_id = companies.get(listing.name)
                if company_id is None:
                    company_id = uuid.uuid4()
                    cursor.execute(
                        "INSERT INTO companies (company_id, name, market_id) VALUES (%s, %s, %s)",
                        (company_id, listing.name, market_id),
                    )
                    companies[listing.name] = company_id

                cursor.execute(
                    "INSERT INTO instruments "
                    "(instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable) "
                    "VALUES (%s, %s, %s, %s, %s, %s, %s) "
                    "ON CONFLICT (exchange_id, symbol) DO UPDATE SET "
                    "asset_class = EXCLUDED.asset_class, currency = EXCLUDED.currency, "
                    "company_id = EXCLUDED.company_id, tradable = EXCLUDED.tradable",
                    (uuid.uuid4(), exchange_id, listing.symbol, listing.asset_class,
                     listing.currency, company_id, listing.active),
                )
                cursor.execute(
                    "INSERT INTO catalog_sync_symbols (exchange_id, symbol) VALUES (%s, %s)",
                    (exchange_id, listing.symbol),
                )

            deactivated = 0
            for market, market_id in market_ids.items():
                asset_classes = sorted({row.asset_class for row in unique_listings.values() if row.market == market})
                cursor.execute(
                    "UPDATE instruments i SET tradable = FALSE "
                    "FROM stock_exchanges e "
                    "WHERE i.exchange_id = e.exchange_id AND e.market_id = %s "
                    "AND i.asset_class = ANY(%s) AND i.tradable = TRUE "
                    "AND NOT EXISTS (SELECT 1 FROM catalog_sync_symbols s "
                    "WHERE s.exchange_id = i.exchange_id AND s.symbol = i.symbol)",
                    (market_id, asset_classes),
                )
                deactivated += cursor.rowcount

    return len(unique_listings), deactivated


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="fetch and validate listings without changing the database")
    args = parser.parse_args()

    api_url = os.environ.get("API_URL", "").strip()
    api_key = os.environ.get("API_KEY", "").strip()
    if not api_url or not api_key:
        parser.error("API_URL and API_KEY must be configured")

    try:
        listings = [
            listing
            for market, instrument_type in SYNC_MARKETS
            for listing in fetch_symbols(api_url, api_key, market, instrument_type)
        ]
        if args.dry_run:
            unique_count = len({(row.market, row.exchange, row.symbol) for row in listings})
            print(f"Validated {len(listings)} catalog listings ({unique_count} unique market/exchange/symbol pairs); database unchanged.")
            return 0

        import psycopg

        connection = psycopg.connect(
            host=os.environ.get("DB_HOST", "localhost"),
            port=int(os.environ.get("DB_PORT", "5432")),
            dbname=os.environ.get("DB_NAME", "nasduqdb"),
            user=os.environ.get("DB_USER", "nasduq_app"),
            password=os.environ.get("DB_PASSWORD", ""),
            connect_timeout=10,
        )
        try:
            imported, deactivated = sync_listings(connection, listings)
        finally:
            connection.close()
        print(f"Catalog sync complete: {imported} listings upserted; {deactivated} missing listings deactivated.")
        return 0
    except Exception as exc:
        print(f"Catalog sync failed: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
