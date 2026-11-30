import logging
import re
import threading
import time
from datetime import datetime, timezone

import yfinance as yf
from fastapi import FastAPI, HTTPException, Query

app = FastAPI(title="nasduq-uk-data-retrieval")
logger = logging.getLogger("uvicorn.error")

SYMBOL_PATTERN = re.compile(r"^[A-Z0-9]{1,10}\.L$")
MAX_SYMBOLS = 50
RETRIES = 2
BACKOFF_SECONDS = 1.0
FAILURE_THRESHOLD = 3
COOLDOWN_SECONDS = 120

_breaker_lock = threading.Lock()
_consecutive_failures = 0
_open_until = 0.0


def _breaker_open() -> bool:
    with _breaker_lock:
        return time.monotonic() < _open_until


def _record_batch(any_success: bool) -> None:
    global _consecutive_failures, _open_until
    with _breaker_lock:
        if any_success:
            _consecutive_failures = 0
            return
        _consecutive_failures += 1
        if _consecutive_failures >= FAILURE_THRESHOLD:
            _open_until = time.monotonic() + COOLDOWN_SECONDS
            _consecutive_failures = 0


def _fetch_quote(symbol: str) -> dict:
    last_error = None
    for attempt in range(RETRIES + 1):
        try:
            info = yf.Ticker(symbol).fast_info
            price = info["last_price"]
            previous_close = info["previous_close"]
            currency = info["currency"]
            if price is None:
                raise ValueError("no price returned")

            # LSE quotes come back in pence ("GBp"); normalise to pounds.
            if currency == "GBp":
                price = price / 100
                previous_close = previous_close / 100 if previous_close is not None else None
                currency = "GBP"

            change = None
            change_percent = None
            if previous_close:
                change = price - previous_close
                change_percent = change / previous_close * 100

            return {
                "symbol": symbol,
                "price": price,
                "currency": currency,
                "change": change,
                "changePercent": change_percent,
                "previousClose": previous_close,
                "asOf": datetime.now(timezone.utc).isoformat(),
                "marketState": "unknown",
            }
        except Exception as exc:
            last_error = exc
            if attempt < RETRIES:
                time.sleep(BACKOFF_SECONDS * (2 ** attempt))
    raise last_error


@app.get("/health")
def health():
    return {"status": "ok"}


# Keep the quote response envelope compatible with the existing Java parser.
@app.get("/quotes")
def quotes(symbols: str = Query(..., description="Comma-separated, e.g. HSBA.L,AZN.L")):
    requested = [s.strip().upper() for s in symbols.split(",") if s.strip()]
    if not requested or len(requested) > MAX_SYMBOLS:
        raise HTTPException(status_code=400, detail=f"Provide 1-{MAX_SYMBOLS} symbols")
    invalid = [s for s in requested if not SYMBOL_PATTERN.match(s)]
    if invalid:
        raise HTTPException(status_code=400, detail=f"Invalid UK symbols: {', '.join(invalid)}")

    if _breaker_open():
        raise HTTPException(status_code=503, detail="yfinance temporarily unavailable")

    results = []
    any_success = False
    for symbol in requested:
        try:
            results.append({
                "symbol": symbol,
                "source": "yfinance",
                "stale": False,
                "quote": _fetch_quote(symbol),
                "error": None,
            })
            any_success = True
        except Exception as exc:
            logger.warning("Quote fetch failed for %s: %s", symbol, type(exc).__name__)
            results.append({
                "symbol": symbol,
                "source": "yfinance",
                "stale": False,
                "quote": None,
                "error": {"code": "UNAVAILABLE", "message": "Quote unavailable", "details": None},
            })

    _record_batch(any_success)
    if not any_success:
        raise HTTPException(status_code=502, detail="yfinance returned no data")

    return {
        "data": {"quotes": results},
        "meta": {"asOf": datetime.now(timezone.utc).isoformat(), "disclaimer": "Data from Yahoo Finance"},
    }