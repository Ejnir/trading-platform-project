import json
import unittest
from unittest.mock import patch

from sync_us_catalog import fetch_symbols, parse_listing


class FakeResponse:
    def __init__(self, payload):
        self.payload = payload

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False

    def read(self):
        return json.dumps(self.payload).encode()


class CatalogParserTests(unittest.TestCase):
    def test_equity_and_etf_map_to_database_asset_classes(self):
        equity = parse_listing(
            {"symbol": "A", "name": "Agilent Technologies, Inc.", "type": "equity",
             "exchange": "NYSE", "market": "US", "currency": "USD", "active": True},
            "US",
            "equity",
        )
        etf = parse_listing(
            {"symbol": "AAA", "name": "Example ETF", "type": "etf",
             "exchange": "NYSEArca", "market": "US", "currency": "USD", "active": True},
            "US",
            "etf",
        )
        indian = parse_listing(
            {"symbol": "RELIANCE", "name": "Reliance Industries Ltd", "type": "equity",
             "exchange": "NSE", "market": "IN", "currency": "INR", "active": True},
            "IN",
            "equity",
        )
        crypto = parse_listing(
            {"symbol": "ADA-USD", "name": "Cardano USD", "type": "crypto",
             "exchange": "CCC", "market": "CRYPTO", "currency": "USD", "active": True},
            "CRYPTO",
            "crypto",
        )
        fx = parse_listing(
            {"symbol": "FX:AUDUSD", "name": "AUD/USD", "type": "fx",
             "exchange": "FX", "market": "FX", "currency": "USD", "active": True},
            "FX",
            "fx",
        )

        self.assertEqual("EQUITY", equity.asset_class)
        self.assertEqual("NASDAQ", parse_listing(
            {"symbol": "B", "name": "Example Corp", "type": "equity",
             "exchange": "NasdaqGM", "market": "US", "currency": "USD", "active": True},
            "US",
            "equity",
        ).exchange)
        self.assertEqual("ETF", etf.asset_class)
        self.assertTrue(equity.active)
        self.assertEqual("IN", indian.market)
        self.assertEqual("INR", indian.currency)
        self.assertEqual("CRYPTO", crypto.asset_class)
        self.assertEqual("FX", fx.asset_class)

    def test_skips_currency_unsupported_by_market(self):
        row = {"symbol": "A", "name": "Company", "type": "equity", "exchange": "NYSE",
               "market": "US", "currency": "GBP", "active": True}
        self.assertIsNone(parse_listing(row, "US", "equity"))

        fx = {"symbol": "FX:AEDSAR", "name": "AED/SAR", "type": "fx", "exchange": "FX",
              "market": "FX", "currency": "SAR", "active": True}
        self.assertIsNone(parse_listing(fx, "FX", "fx"))

    def test_rejects_wrong_market(self):
        row = {"symbol": "A", "name": "Company", "type": "equity", "exchange": "NYSE",
               "market": "IN", "currency": "USD", "active": True}
        with self.assertRaises(ValueError):
            parse_listing(row, "US", "equity")

    @patch("sync_us_catalog.urllib.request.urlopen")
    def test_fetches_all_cursor_pages(self, urlopen):
        urlopen.side_effect = [
            FakeResponse({"data": {"symbols": [
                {"symbol": "A", "name": "Company A", "type": "equity", "exchange": "NYSE",
                 "market": "US", "currency": "USD", "active": True}
            ], "cursor": "next-page"}}),
            FakeResponse({"data": {"symbols": [
                {"symbol": "B", "name": "Company B", "type": "equity", "exchange": "NasdaqGM",
                 "market": "US", "currency": "USD", "active": True}
            ], "cursor": None}}),
        ]

        listings = fetch_symbols("https://api.example", "test-key", "US", "equity")

        self.assertEqual(["A", "B"], [listing.symbol for listing in listings])
        second_url = urlopen.call_args_list[1].args[0].full_url
        self.assertIn("cursor=next-page", second_url)
        self.assertIn("market=US", second_url)
        self.assertIn("type=equity", second_url)

    @patch("sync_us_catalog.urllib.request.urlopen")
    def test_fetches_indian_equities(self, urlopen):
        urlopen.return_value = FakeResponse({"data": {"symbols": [
            {"symbol": "RELIANCE", "name": "Reliance Industries Ltd", "type": "equity",
             "exchange": "NSE", "market": "IN", "currency": "INR", "active": True}
        ], "cursor": None}})

        listings = fetch_symbols("https://api.example", "test-key", "IN", "equity")

        self.assertEqual(["RELIANCE"], [listing.symbol for listing in listings])
        self.assertIn("market=IN", urlopen.call_args.args[0].full_url)


if __name__ == "__main__":
    unittest.main()
