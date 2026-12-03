CREATE TABLE IF NOT EXISTS news_articles (
    news_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    headline VARCHAR NOT NULL,
    source VARCHAR NOT NULL,
    published_at TIMESTAMPTZ NOT NULL,
    url VARCHAR
);

CREATE INDEX IF NOT EXISTS news_articles_published_at_idx ON news_articles(published_at DESC);

INSERT INTO news_articles (headline, source, published_at)
SELECT v.headline, v.source, now() - v.age
FROM (VALUES
  ('Tech stocks rally as inflation cools',               'MarketWatch', INTERVAL '1 hour'),
  ('Fed signals steady rates through next quarter',      'Reuters',     INTERVAL '3 hours'),
  ('Chipmakers lead Nasdaq to new highs',                'Bloomberg',   INTERVAL '5 hours'),
  ('Earnings season: what investors should watch',       'CNBC',        INTERVAL '1 day'),
  ('Oil slips as supply concerns ease',                  'Financial Times', INTERVAL '2 days'),
  ('Retail sales beat forecasts ahead of the holidays',  'Reuters',     INTERVAL '3 days')
) AS v(headline, source, age)
WHERE NOT EXISTS (SELECT 1 FROM news_articles n WHERE n.headline = v.headline);
