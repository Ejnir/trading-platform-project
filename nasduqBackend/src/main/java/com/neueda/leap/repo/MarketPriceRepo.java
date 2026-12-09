package com.neueda.leap.repo;

import com.neueda.leap.entity.MarketPrice;
import com.neueda.leap.entity.MarketPriceId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface MarketPriceRepo extends JpaRepository<MarketPrice, MarketPriceId> {

    interface PriceMove {
        String getSymbol();
        String getCurrency();
        BigDecimal getPrice();
        BigDecimal getPreviousClose();
    }

    interface DailyHoldingsValue {
        String getDay();
        String getCurrency();
        BigDecimal getHoldingsValue();
    }

    // Keep live quote requests bounded to the dashboard's featured US equities.
    @Query(nativeQuery = true, value = """
            SELECT i.symbol AS symbol, i.currency AS currency,
                   latest.close_price AS price, previous.close_price AS "previousClose"
            FROM instruments i
            LEFT JOIN LATERAL (SELECT close_price FROM market_prices mp
                          WHERE mp.instrument_id = i.instrument_id AND mp.close_price IS NOT NULL
                          ORDER BY mp.price_date DESC LIMIT 1) latest ON TRUE
            LEFT JOIN LATERAL (SELECT close_price FROM market_prices mp
                          WHERE mp.instrument_id = i.instrument_id AND mp.close_price IS NOT NULL
                          ORDER BY mp.price_date DESC OFFSET 1 LIMIT 1) previous ON TRUE
            WHERE i.symbol IN ('AAPL', 'AMD', 'AMZN', 'AVGO', 'GOOGL', 'JPM', 'META', 'MSFT',
                               'NFLX', 'NVDA', 'ORCL', 'TSLA', 'V', 'WMT', 'XOM')
            ORDER BY i.symbol
            """)
    List<PriceMove> findLatestMoves();

    @Query(nativeQuery = true, value = """
            SELECT to_char(mp.price_date AT TIME ZONE 'UTC', 'YYYY-MM-DD') AS day,
                   i.currency AS currency,
                   SUM(h.quantity * mp.close_price) AS "holdingsValue"
            FROM holdings h
            JOIN market_prices mp ON mp.instrument_id = h.instrument_id
            JOIN instruments i ON i.instrument_id = h.instrument_id
            WHERE h.account_id = :accountId AND mp.price_date >= :since AND mp.close_price IS NOT NULL
            GROUP BY day, i.currency
            ORDER BY day
            """)
    List<DailyHoldingsValue> findDailyHoldingsValue(@Param("accountId") UUID accountId,
                                                    @Param("since") Instant since);
}
