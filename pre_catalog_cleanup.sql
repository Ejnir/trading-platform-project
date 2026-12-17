--
-- PostgreSQL database dump
--

\restrict KcsSWzke1EscvpsLYFD6FdEmYRPvmNSZaVP2GCrhHxCxLBVcfjd3DCBfVfkw16z

-- Dumped from database version 16.16
-- Dumped by pg_dump version 16.16

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: account_balances; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.account_balances (
    account_id uuid NOT NULL,
    currency character varying NOT NULL,
    amount numeric DEFAULT 0 NOT NULL,
    CONSTRAINT account_balances_currency_check CHECK (((currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[])))
);


ALTER TABLE public.account_balances OWNER TO postgres;

--
-- Name: accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accounts (
    account_id uuid NOT NULL,
    user_id uuid NOT NULL,
    account_name character varying NOT NULL,
    role character varying NOT NULL,
    status character varying NOT NULL,
    cash_balance numeric,
    CONSTRAINT accounts_role_check CHECK (((role)::text = ANY ((ARRAY['INVESTOR'::character varying, 'ANALYST'::character varying, 'TRADING_HEAD'::character varying, 'ADMIN'::character varying])::text[]))),
    CONSTRAINT accounts_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'FROZEN'::character varying, 'CLOSED'::character varying])::text[])))
);


ALTER TABLE public.accounts OWNER TO postgres;

--
-- Name: cash_movements; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cash_movements (
    movement_id uuid NOT NULL,
    account_id uuid NOT NULL,
    movement_type character varying NOT NULL,
    amount numeric NOT NULL,
    occurred_at timestamp with time zone,
    currency character varying NOT NULL,
    fx_rate numeric,
    order_event_id uuid,
    CONSTRAINT cash_movements_currency_check CHECK (((currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[])))
);


ALTER TABLE public.cash_movements OWNER TO postgres;

--
-- Name: companies; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.companies (
    company_id uuid NOT NULL,
    name character varying NOT NULL,
    market_id uuid NOT NULL
);


ALTER TABLE public.companies OWNER TO postgres;

--
-- Name: holdings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.holdings (
    holding_id uuid NOT NULL,
    account_id uuid NOT NULL,
    instrument_id uuid NOT NULL,
    quantity integer NOT NULL,
    average_cost numeric NOT NULL
);


ALTER TABLE public.holdings OWNER TO postgres;

--
-- Name: instruments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.instruments (
    instrument_id uuid NOT NULL,
    exchange_id uuid NOT NULL,
    symbol character varying NOT NULL,
    asset_class character varying,
    currency character varying NOT NULL,
    company_id uuid,
    tradable boolean NOT NULL,
    CONSTRAINT instruments_asset_class_check CHECK (((asset_class)::text = ANY ((ARRAY['EQUITY'::character varying, 'ETF'::character varying, 'BOND'::character varying, 'CRYPTO'::character varying, 'FX'::character varying])::text[]))),
    CONSTRAINT instruments_currency_check CHECK (((currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[])))
);


ALTER TABLE public.instruments OWNER TO postgres;

--
-- Name: login_attempts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.login_attempts (
    attempt_key character varying(64) NOT NULL,
    failures integer NOT NULL,
    lock_level integer NOT NULL,
    locked_until bigint NOT NULL,
    last_seen bigint NOT NULL
);


ALTER TABLE public.login_attempts OWNER TO postgres;

--
-- Name: market_prices; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.market_prices (
    instrument_id uuid NOT NULL,
    price_date timestamp with time zone NOT NULL,
    close_price numeric
);


ALTER TABLE public.market_prices OWNER TO postgres;

--
-- Name: markets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.markets (
    market_id uuid NOT NULL,
    market_symbol character varying NOT NULL
);


ALTER TABLE public.markets OWNER TO postgres;

--
-- Name: news_articles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.news_articles (
    news_id uuid DEFAULT gen_random_uuid() NOT NULL,
    headline character varying NOT NULL,
    source character varying NOT NULL,
    published_at timestamp with time zone NOT NULL,
    url character varying
);


ALTER TABLE public.news_articles OWNER TO postgres;

--
-- Name: order_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.order_events (
    event_id uuid NOT NULL,
    account_id uuid,
    trade_date timestamp with time zone NOT NULL,
    settlement_date timestamp with time zone,
    amount numeric NOT NULL,
    instrument_id uuid NOT NULL,
    quantity integer NOT NULL,
    side character varying NOT NULL,
    status character varying NOT NULL,
    order_id uuid,
    CONSTRAINT order_events_side_check CHECK (((side)::text = ANY ((ARRAY['BUY'::character varying, 'SELL'::character varying, 'UNKNOWN'::character varying])::text[]))),
    CONSTRAINT order_events_status_check CHECK (((status)::text = ANY ((ARRAY['SUBMITTED'::character varying, 'ACCEPTED'::character varying, 'PARTIALLY_FILLED'::character varying, 'FILLED'::character varying, 'REJECTED'::character varying, 'USER_CANCELLED'::character varying, 'SYSTEM_CANCELLED'::character varying])::text[])))
);


ALTER TABLE public.order_events OWNER TO postgres;

--
-- Name: order_status_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.order_status_history (
    history_id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_id uuid NOT NULL,
    status character varying NOT NULL,
    changed_at timestamp with time zone NOT NULL,
    CONSTRAINT order_status_history_status_check CHECK (((status)::text = ANY ((ARRAY['SUBMITTED'::character varying, 'ACCEPTED'::character varying, 'PARTIALLY_FILLED'::character varying, 'FILLED'::character varying, 'REJECTED'::character varying, 'USER_CANCELLED'::character varying, 'SYSTEM_CANCELLED'::character varying])::text[])))
);


ALTER TABLE public.order_status_history OWNER TO postgres;

--
-- Name: orders; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.orders (
    order_id uuid DEFAULT gen_random_uuid() NOT NULL,
    account_id uuid NOT NULL,
    instrument_id uuid NOT NULL,
    side character varying NOT NULL,
    quantity integer NOT NULL,
    status character varying NOT NULL,
    trade_date timestamp with time zone NOT NULL,
    settlement_currency character varying,
    CONSTRAINT orders_settlement_currency_check CHECK (((settlement_currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[]))),
    CONSTRAINT orders_side_check CHECK (((side)::text = ANY ((ARRAY['BUY'::character varying, 'SELL'::character varying, 'UNKNOWN'::character varying])::text[]))),
    CONSTRAINT orders_status_check CHECK (((status)::text = ANY ((ARRAY['SUBMITTED'::character varying, 'ACCEPTED'::character varying, 'PARTIALLY_FILLED'::character varying, 'FILLED'::character varying, 'REJECTED'::character varying, 'USER_CANCELLED'::character varying, 'SYSTEM_CANCELLED'::character varying])::text[])))
);


ALTER TABLE public.orders OWNER TO postgres;

--
-- Name: stock_exchanges; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stock_exchanges (
    exchange_id uuid NOT NULL,
    name character varying NOT NULL,
    market_id uuid NOT NULL,
    region character varying NOT NULL,
    currency character varying NOT NULL,
    CONSTRAINT stock_exchanges_currency_check CHECK (((currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[]))),
    CONSTRAINT stock_exchanges_region_check CHECK (((region)::text = ANY ((ARRAY['US'::character varying, 'UK'::character varying, 'IN'::character varying, 'FX'::character varying, 'CRYPTO'::character varying])::text[])))
);


ALTER TABLE public.stock_exchanges OWNER TO postgres;

--
-- Name: user_settings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_settings (
    user_id uuid NOT NULL,
    default_currency character varying NOT NULL,
    default_market_id uuid,
    jumpscares boolean DEFAULT false NOT NULL,
    jumpscare_min_delay_seconds integer DEFAULT 180 NOT NULL,
    jumpscare_max_delay_seconds integer DEFAULT 600 NOT NULL,
    volume integer DEFAULT 80 NOT NULL,
    muted boolean DEFAULT false NOT NULL,
    CONSTRAINT user_settings_default_currency_check CHECK (((default_currency)::text = ANY ((ARRAY['USD'::character varying, 'GBP'::character varying, 'INR'::character varying])::text[]))),
    CONSTRAINT user_settings_jumpscare_delay_order_check CHECK ((jumpscare_min_delay_seconds < jumpscare_max_delay_seconds)),
    CONSTRAINT user_settings_jumpscare_max_delay_seconds_check CHECK (((jumpscare_max_delay_seconds >= 2) AND (jumpscare_max_delay_seconds <= 86400))),
    CONSTRAINT user_settings_jumpscare_min_delay_seconds_check CHECK (((jumpscare_min_delay_seconds >= 1) AND (jumpscare_min_delay_seconds <= 86399))),
    CONSTRAINT user_settings_volume_check CHECK (((volume >= 0) AND (volume <= 100)))
);


ALTER TABLE public.user_settings OWNER TO postgres;

--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    user_id uuid NOT NULL,
    username character varying NOT NULL,
    email character varying NOT NULL,
    hashed_password character varying NOT NULL,
    session_version integer DEFAULT 0 NOT NULL,
    role character varying DEFAULT 'USER'::character varying NOT NULL,
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['USER'::character varying, 'ADMIN'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Data for Name: account_balances; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.account_balances (account_id, currency, amount) FROM stdin;
d0611598-517d-4901-91a8-b87bfe92fbb1	USD	8119.20
0efd5c32-bcca-4231-b051-5b5ab6a21b84	USD	9955180.00000
fc323f4d-f6a9-4e18-a852-139db7c7db3f	USD	1001000000
d2ea7e9a-db84-4459-8f7b-69897b09c44b	USD	673430000.00
294d2e53-429a-41e2-bcde-9b2cefbf51e8	USD	3795170000.00
fc08d227-30bb-46b2-a011-da9bb04e0f34	USD	99672.50
\.


--
-- Data for Name: accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.accounts (account_id, user_id, account_name, role, status, cash_balance) FROM stdin;
d0611598-517d-4901-91a8-b87bfe92fbb1	831edc1e-62ec-45c0-9118-eaf5fca78484	johnsmith1investor	INVESTOR	ACTIVE	\N
0dd3e2bb-e648-4c55-b524-2acd1c7111ad	62035715-5708-4148-9334-13bf47cc6cba	testuser2	INVESTOR	ACTIVE	\N
585e58ae-471e-461c-92ca-43555800a8cb	19001fb6-c696-45f2-932d-98c4e32b0550	shem shem	INVESTOR	ACTIVE	\N
c8937ef6-8238-4153-8410-6e02f4132228	e25737f0-0ddb-4246-9680-18029b14cb58	sha1	INVESTOR	ACTIVE	\N
9fd8bfa7-dae5-438d-a291-1919cd63a50e	831edc1e-62ec-45c0-9118-eaf5fca78484	testuser1th	TRADING_HEAD	ACTIVE	0
e68a7e1e-e86b-4684-a157-c5f8ab257243	831edc1e-62ec-45c0-9118-eaf5fca78484	t	ANALYST	ACTIVE	0
0efd5c32-bcca-4231-b051-5b5ab6a21b84	b583c554-f76b-43fd-a4be-fd27effd60dc	goat	INVESTOR	ACTIVE	0
1049dd9e-6a48-49f8-9c7d-6c33a180369b	16655ff0-d04a-4423-9e79-db21d33c009a	wemby	TRADING_HEAD	ACTIVE	0
1c460f63-72a3-422e-a1b4-a7ca7e9bdde8	90228782-ff8f-4ffb-a6cb-312d94d672b8	admin	TRADING_HEAD	ACTIVE	0
9c4df84e-add1-4475-afad-bfa28e6f00b7	de0e0ff4-64a6-471c-b5ad-d1752cbd81a2	me	TRADING_HEAD	ACTIVE	0
c92f6e9a-e23b-4723-a0fa-1ead11afb607	c108544a-6df8-461d-af26-87628c796608	Admin	ADMIN	ACTIVE	0
11111e69-1ee4-4cea-ae72-6af96fc427cc	de0e0ff4-64a6-471c-b5ad-d1752cbd81a2	me2	ANALYST	ACTIVE	0
294d2e53-429a-41e2-bcde-9b2cefbf51e8	16655ff0-d04a-4423-9e79-db21d33c009a	mbappeee	INVESTOR	ACTIVE	0
d2ea7e9a-db84-4459-8f7b-69897b09c44b	90228782-ff8f-4ffb-a6cb-312d94d672b8	jacky chen	INVESTOR	ACTIVE	0
fc323f4d-f6a9-4e18-a852-139db7c7db3f	de0e0ff4-64a6-471c-b5ad-d1752cbd81a2	me3	INVESTOR	ACTIVE	0
1abac7d2-aad9-425b-9315-89c3d486d43e	b53db837-3332-480b-97db-06ac917bee50	ekim	INVESTOR	ACTIVE	0
fc08d227-30bb-46b2-a011-da9bb04e0f34	6930264f-a021-40ed-a4b4-9858c332905b	Investor	INVESTOR	ACTIVE	0
\.


--
-- Data for Name: cash_movements; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cash_movements (movement_id, account_id, movement_type, amount, occurred_at, currency, fx_rate, order_event_id) FROM stdin;
158952de-992f-4f65-94c7-5b3bd179a99b	d0611598-517d-4901-91a8-b87bfe92fbb1	DEPOSIT	10000	2026-12-16 20:38:56.971452+00	USD	\N	\N
16c135af-656c-4a6a-a848-624847d843cf	d0611598-517d-4901-91a8-b87bfe92fbb1	BUY	-247.95	2026-12-16 20:39:45.505563+00	USD	\N	cb31e4fc-5970-48e4-ab66-887913083448
b7a7c478-ce60-407e-8dab-8acb2ac8ffc5	d0611598-517d-4901-91a8-b87bfe92fbb1	BUY	-1632.85	2026-12-16 21:36:04.330179+00	USD	\N	d34f8135-1e03-4270-a1ba-656f16026722
7c06fdf8-195a-4e87-b089-fd45f9478909	0efd5c32-bcca-4231-b051-5b5ab6a21b84	DEPOSIT	10000000	2026-12-17 01:44:04.672385+00	USD	\N	\N
777d46f7-aa6c-4354-8035-38ff58f84713	0efd5c32-bcca-4231-b051-5b5ab6a21b84	BUY	-44820.00000	2026-12-17 01:45:00.753583+00	USD	\N	265eea5a-3e98-46f5-beeb-474d4020867c
76de1119-e8bf-4bae-abdb-0e93e1f98da2	fc323f4d-f6a9-4e18-a852-139db7c7db3f	DEPOSIT	1000000	2026-12-17 01:45:59.764971+00	USD	\N	\N
6cdc5692-adf9-4352-bd9e-33c3effc5386	d2ea7e9a-db84-4459-8f7b-69897b09c44b	DEPOSIT	1000000000	2026-12-17 01:46:06.961775+00	USD	\N	\N
5bbc0996-a5dd-4582-b125-c3f66b779aeb	fc323f4d-f6a9-4e18-a852-139db7c7db3f	DEPOSIT	1000000000	2026-12-17 01:46:07.11916+00	USD	\N	\N
1456bb3a-fdcb-4bd6-b4f3-eca31f054341	294d2e53-429a-41e2-bcde-9b2cefbf51e8	DEPOSIT	10000000000	2026-12-17 01:46:25.876284+00	USD	\N	\N
87120870-aa04-465d-b08f-ead79fc78eb3	d2ea7e9a-db84-4459-8f7b-69897b09c44b	BUY	-326570000.00	2026-12-17 01:47:08.075487+00	USD	\N	69e06c24-b7bd-4768-a2e3-4e0bab782e65
8f1e6d94-dc98-4ac6-b2c9-97d36fa1ed2c	294d2e53-429a-41e2-bcde-9b2cefbf51e8	BUY	-6204830000.00	2026-12-17 01:47:33.738016+00	USD	\N	b3938955-8341-49f1-bc01-5ebf63f648c0
a0d75f97-1efc-4f7c-b6d0-a7989041c3f5	fc08d227-30bb-46b2-a011-da9bb04e0f34	DEPOSIT	100000	2026-12-17 02:01:48.523451+00	USD	\N	\N
ba5ba151-8a7f-48b9-8661-a7ab4c567085	fc08d227-30bb-46b2-a011-da9bb04e0f34	BUY	-327.50	2026-12-17 02:02:46.786554+00	USD	\N	aaa4d19a-657c-42fc-b6e1-f19702c773e5
\.


--
-- Data for Name: companies; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.companies (company_id, name, market_id) FROM stdin;
e7f4ebd0-0afb-48ad-b63f-fab85099a3e1	Tesla Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
038a8b0d-457a-4f08-a81f-d42d8c325a38	Amazon.com Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
886021eb-070a-49df-8cb2-6efb891f009a	Microsoft Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
508a4dde-3f39-48d7-ae00-ee3b7099d7a5	Apple Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
c872055c-97d0-4fce-bd8b-ecc0db6d7c2e	NVIDIA Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
32631aa7-4c1b-438e-8480-9b649dcc5c47	Meta Platforms Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
a37e41d0-5396-43cc-bd61-f380a7f53417	Alphabet Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
9176df4b-b543-436d-a290-2611e668cbb4	Keurig Dr Pepper Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
d2fc84c7-3996-4e5b-98cc-759a304c8751	Applied Materials Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
09e8dff0-338a-4c2e-b30d-ea8505a8e379	Advanced Micro Devices Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
77eabc72-a0ca-4d8a-917e-2d26b5b0143f	Salesforce Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
8ca43022-fd51-4669-a5aa-5ba56c1dab70	Nike Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
e58cfbd9-588c-46b9-ad7b-d39d23ee1624	Airbnb Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
408e5c1e-2328-4b90-87ce-c9d14bbac616	Intuit Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
99de5246-6699-40bb-8b47-4670ab5f6ad6	Caterpillar Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
afb8e8be-624e-47d6-9975-5e0047eb4943	Atlassian Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
4473d5dc-f715-4c6b-b344-f036c8e97acd	CVS Health Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
71e02709-8e03-4185-856d-1d78a6f64a70	RTX Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
161720e6-fd34-4a18-812e-98bf3181ee0d	Bajaj Finance Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
3f642752-0fcb-482f-b06a-4626e951cefa	3M Co	65d0e4a9-d017-4560-a887-bd1305b826a5
047c9096-beb9-4aa9-b3a9-353cdfdcb17a	Booking Holdings Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
aad40412-d934-4ff9-8ed9-70cce7030717	Coinbase Global Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
c84c763c-d9a9-443a-942a-0e9f4bb70a3f	Pfizer Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
3ba27e3e-f901-4ce6-9348-444ebce9982d	Electronic Arts Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
45d2a99e-8d28-458c-9baf-0c6f2f62a9bf	Maruti Suzuki India Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
ac9881b0-b656-4e17-bd9c-302c81635387	Marriott International Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
621f365b-c25f-4ce2-b326-ed1f92d5a861	International Business Machines Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
3dd933ea-df91-4155-8a83-4765bb74a6ad	Mastercard Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
c84ce63b-e0e8-4cf8-974e-7fdf9d64cee2	Cisco Systems Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
f3c711a5-3616-427c-ba05-4a8b8d05be54	Berkshire Hathaway Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
fcaf97c0-9777-4d64-a816-36efee255468	PayPal Holdings Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
2b81a582-fbf6-4051-ab80-bbbd8525d604	Wells Fargo & Co	65d0e4a9-d017-4560-a887-bd1305b826a5
8fc098aa-f157-4374-99f8-e6e91da4a44b	HSBC Holdings plc	2a842ab4-91b9-44ca-8971-c3db02e59339
6d4dd1cc-da14-47a4-99b9-1e36799cbffe	ServiceNow Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
54062f58-b6e9-484b-a49f-3344216f2862	Diageo plc	2a842ab4-91b9-44ca-8971-c3db02e59339
c6f39ded-d5db-47a6-b1b5-f52cd83619d3	CrowdStrike Holdings Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
7af83fb7-956c-4ac5-8b6f-6b4fadb42988	BP p.l.c.	2a842ab4-91b9-44ca-8971-c3db02e59339
a124eb62-67c9-4bd8-9562-02685e4af48b	Analog Devices Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
56ca98aa-5ae3-4241-86a6-6ba31b6cfc37	Barclays plc	2a842ab4-91b9-44ca-8971-c3db02e59339
d768252b-2c4b-4657-a90b-3835fa01f4ac	Merck & Co Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
9fa57d81-3345-45d2-b9bb-475d23dd8082	ConocoPhillips	65d0e4a9-d017-4560-a887-bd1305b826a5
741e200e-1c68-4b8d-9d37-15928b0f200d	Walmart Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
fbbcf8b7-a002-49ac-aa70-74d0957f0a41	Ford Motor Co	65d0e4a9-d017-4560-a887-bd1305b826a5
2c38937b-7ee0-4c58-bdf4-99204fea6e21	Automatic Data Processing Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
10fe3cba-30c4-46fa-9315-a32e5321060f	State Bank of India	b57fb368-bdf4-43f7-836f-4f566891f4e9
acf9d5b2-b1ee-4802-b1d4-a2287bc026be	MercadoLibre Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
459b8ae7-bd46-4965-9828-5bf8c78d83f0	Titan Company Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
ca226169-a754-480d-99b6-7db0eb725f4f	Datadog Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
d4ddd297-29b0-46fd-9073-3cd42b784b09	Abbott Laboratories	65d0e4a9-d017-4560-a887-bd1305b826a5
f58a8dc6-5f4a-447a-ac2a-721d6cff2534	American Express Co	65d0e4a9-d017-4560-a887-bd1305b826a5
054dc0b0-71f0-4a30-acd0-9776112b792c	KLA Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
481e29be-7e6e-4f03-afed-f11df09e4e0d	Cadence Design Systems Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
a63a643d-4957-4fe0-a551-405b310ff617	United Parcel Service Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
a0c7cacf-16fd-4f8d-9c34-1f815ad4f4a1	Tata Steel Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
fa5dffe4-98d4-46de-9604-eae4bf5792f0	Lockheed Martin Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
73a07874-f21d-4cfc-9b63-444bfbf46a13	National Grid plc	2a842ab4-91b9-44ca-8971-c3db02e59339
ac2728d4-dc49-4eac-9146-8bf1d9ddef36	Target Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
164e89d3-cb0d-4865-9063-c114670e2bcd	FedEx Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
e206ff06-1743-43a5-928c-d16266db3cea	Altria Group Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
223cc0d5-4976-485b-9d0b-22b50a374757	Zoom Communications Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
0e9224d6-14ea-4967-ad08-8ca2930f78f8	AbbVie Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
2cf2611a-4c03-4b3d-91ec-9c6e27197e8a	Chevron Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
9b0b739d-691e-42a9-a67b-72882e0cb00d	Walt Disney Co	65d0e4a9-d017-4560-a887-bd1305b826a5
4aa3dfc6-b29a-4fcd-ba4d-dc4fcdb1d1bd	Axis Bank Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
1c6e0c28-5e69-46e3-ba5b-a0f0cdeb4735	Infosys Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
4cec1505-9985-40e3-bc55-4b73e9cd3a08	Shopify Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
adc31998-1822-4ea8-a4af-67009d5609a9	Larsen & Toubro Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
89b2ca2d-2747-4bd9-8fa7-42fa7d05a325	NextEra Energy Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
d5b68467-54d3-4179-abf8-93021e1ca180	British American Tobacco plc	2a842ab4-91b9-44ca-8971-c3db02e59339
436c1d56-26e6-4b24-8302-617a5f067c2c	Marvell Technology Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
0c521342-37ce-4a4f-a9e6-e950e767d00a	Home Depot Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
ffef545a-73d0-4c61-95f6-4a9848c5f0b7	Coca-Cola Co	65d0e4a9-d017-4560-a887-bd1305b826a5
4c245422-1d0b-4db9-8c2a-0c8c2c2232e6	Palantir Technologies Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
71d299ce-ec70-4f65-9b1b-a9b6e180427f	Morgan Stanley	65d0e4a9-d017-4560-a887-bd1305b826a5
35ac71a3-06fa-4227-aebe-b58f78ade2b0	Verizon Communications Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
0bebfc16-63a7-4b6d-bea7-aaf136b20076	CSX Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
74e28473-e28b-4a5c-a89b-c7663b203cc4	Honeywell International Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
5818437c-4cf5-4f86-b9ba-5b54c5e4bbbb	General Motors Co	65d0e4a9-d017-4560-a887-bd1305b826a5
0c81d2e2-6e6f-4c02-aa99-150da4797efb	ITC Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
b7cda866-b3a5-4bc5-8d72-020261e56f55	Texas Instruments Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
d9385882-1e4c-475f-843c-ba668e430fcc	Boeing Co	65d0e4a9-d017-4560-a887-bd1305b826a5
f94aec7b-0102-47db-9f8f-a88fb1659056	Mondelez International Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
59aa9519-1675-4e6e-8db3-a4263cac0280	Thermo Fisher Scientific Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
a30790ef-5585-4224-b5fc-cb4cb96b5166	Vodafone Group plc	2a842ab4-91b9-44ca-8971-c3db02e59339
fea50f76-2be6-4656-a950-a7d1fb6069c5	PepsiCo Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
b9e0eaa1-075e-4185-9078-ddbabef1ad53	Rio Tinto plc	2a842ab4-91b9-44ca-8971-c3db02e59339
e7a230ce-9831-413b-9892-6714560bfb17	HDFC Bank Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
56f98cf9-c905-47e4-a7d9-e3d8042b5e92	Synopsys Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
52d66bf1-e2df-4c60-b8fd-5864991fce4d	Netflix Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
e7529fce-58ba-4b85-85f4-a4fff440eebc	McDonald's Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
d6c7d4f7-3bfa-4eea-ad0a-832e4121665e	JPMorgan Chase & Co	65d0e4a9-d017-4560-a887-bd1305b826a5
e0da9cee-9cee-419f-b560-d6f247d14216	Starbucks Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
396e3ba0-f8f2-4fe1-9306-c06f1926151f	Citigroup Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
897ec129-7e79-4e96-9ec2-c70ecc631c14	Costco Wholesale Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
60273971-12e3-4431-af41-b8ea6d76c25e	Goldman Sachs Group Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
47a994be-b9e0-4e44-82cb-e1100a872804	Lululemon Athletica Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
f9912a50-efc3-4406-aba2-fb883af88624	Oracle Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
9cec5ce4-15ca-45b2-80ab-c6e478356d74	Snowflake Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
9d54ebad-1cef-48da-be12-728f380ac87c	Micron Technology Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
3d01f4c7-d3f8-4641-8c47-3649659ba4ee	Eli Lilly and Co	65d0e4a9-d017-4560-a887-bd1305b826a5
899ef2c8-48ba-459d-a6cc-afa6283444ce	Shell plc	2a842ab4-91b9-44ca-8971-c3db02e59339
73924c4e-1c73-46d7-a5b7-2705a41d8f50	Exxon Mobil Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
a3625d8d-2ac9-4106-bdf3-14cedfb6e0b4	Charles Schwab Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
a005ed2c-3488-4943-ab92-0fe1d1fbdf7a	Intuitive Surgical Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
bc4be81a-866f-49a5-baad-ac32ace4b737	Visa Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
866bf48c-4061-4e5c-8737-56111e2ed8a1	Qualcomm Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
b7f74122-4a07-4e10-904e-d2505750a0ad	AstraZeneca plc	2a842ab4-91b9-44ca-8971-c3db02e59339
7d53183c-8ea7-4202-89b7-4119fb9842b1	Lam Research Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
49dfad0a-e366-4316-8c0f-1eb1482e2dc4	Procter & Gamble Co	65d0e4a9-d017-4560-a887-bd1305b826a5
eec59a96-1a4f-45ea-a86f-bcd5787ca781	SLB	65d0e4a9-d017-4560-a887-bd1305b826a5
51aa71da-7638-4662-8c9a-133856ad91a5	Reliance Industries Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
382aca84-69e7-4d1c-8166-4e9db9743c69	Adobe Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
8e1db566-7a2f-4046-b1b9-af0bf29bc0a5	Johnson & Johnson	65d0e4a9-d017-4560-a887-bd1305b826a5
9d2e35e3-e7fb-40e7-ad6c-e6e58062444b	Palo Alto Networks Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
9a2c46a4-fb3e-4d44-b9ca-cc858109d99e	GE Aerospace	65d0e4a9-d017-4560-a887-bd1305b826a5
c8157629-95e5-4809-a66f-801c2e2ed7fa	AT&T Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
e90d2462-6ab6-4f7c-81d1-b2aaf407971c	Amgen Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
46fa574d-020d-45ce-aa87-14f92831698e	GSK plc	2a842ab4-91b9-44ca-8971-c3db02e59339
f4c9b098-826c-49b9-9de5-5d1aa71e43f5	O'Reilly Automotive Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
f0b8f33f-f1b8-479a-bad6-ed74e0adb8ae	ICICI Bank Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
5c511bc9-dc7e-49cc-a52c-3d5c820b70a6	Lloyds Banking Group plc	2a842ab4-91b9-44ca-8971-c3db02e59339
aac0a9a0-a2a2-401c-b331-679c3df483d2	HCL Technologies Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
db01874c-39c3-45f2-b3ae-3d040597ce8e	Broadcom Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
4c8c555a-ca62-4807-b7ec-4b4e243b10f1	Deere & Co	65d0e4a9-d017-4560-a887-bd1305b826a5
d28731a1-aa94-479b-a9aa-a57b75c273d1	Hindustan Unilever Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
e9e009c6-618c-4a26-8554-aa381b535967	Gilead Sciences Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
03211db4-7cfe-4a14-8ec8-d970a0376932	Bank of America Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
e0ba9b08-84ad-4cd9-b24d-60fbfb4e5c9c	TJX Companies Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
096a7449-dfaf-4fc7-8e71-8a85da76a1cd	Kotak Mahindra Bank Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
8fb0388c-45a7-422b-ba01-9efe4a41a171	Lowe's Companies Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
e62bfae0-63a8-4dc6-8b9f-57623cd5c22c	S&P Global Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
cd1a0267-2a9d-440e-8a14-94307140270b	Comcast Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
3435f436-fa68-4603-981b-9eb88a6b0f9f	Uber Technologies Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
817f7224-7664-4905-b96c-2d365e0851da	Roku Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
cfad308e-9aa2-490f-8a61-2d0cd32ec048	Intel Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
49e0075e-8a25-44c8-8725-37c3487e7782	Tata Consultancy Services Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
eddfb3ff-dcd4-4ee4-b12f-26387f78c3bc	Philip Morris International Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
6553426d-68dc-4ead-a4ea-a005b45b6980	Sun Pharmaceutical Industries Ltd	b57fb368-bdf4-43f7-836f-4f566891f4e9
536a2eb2-4bb2-402d-b1c9-c6389b84e784	Unilever plc	2a842ab4-91b9-44ca-8971-c3db02e59339
45d22ab8-4601-4e84-bcc4-f7114aea3528	UnitedHealth Group Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
c0f72889-ab63-4890-96e6-d48f14e29a3b	BlackRock Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
e3b84a1d-ba40-4419-873b-00cc4e32a8c3	Agilent Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a26c4d3a-6b3e-408a-bbe8-b9025c796805	Alcoa Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
caa1fafb-8fac-4f94-b413-e86bd7c6d05f	ATA Creativity Global	65d0e4a9-d017-4560-a887-bd1305b826a5
74760382-4162-4605-89e3-547aecbaa80c	Armada Acquisition Corp. III	65d0e4a9-d017-4560-a887-bd1305b826a5
ec57524e-0993-48b1-bf7f-88c291488183	Abony Acquisition Corp. I	65d0e4a9-d017-4560-a887-bd1305b826a5
0cbcc382-3409-4aa9-a2ed-ba9eb07f072f	Apogee Acquisition Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
c6119938-87db-4013-81c3-be3cb63ffb09	American Airlines Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
daa3fa49-b457-4603-8a2b-8899277f9658	Atlantic American Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0c6561c2-5e9a-41fe-b079-a6c067814fe2	Applied Optoelectronics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
19312c12-1577-42a4-b510-d123f78bb5b2	AAON, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c09a97d8-9426-422e-82a5-442ec04cf7c4	Advance Auto Parts, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0338753a-f834-4933-90c9-d20541bb3619	Apple Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
51bdca23-69df-4b01-a776-3a23021c3d54	Aardvark Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dafb4b96-e0f8-440f-a16f-3138e48025db	Airtel Africa Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
086c924e-dbe4-4cdc-8095-f4cc027c26fb	AirAsia Group Berhad	65d0e4a9-d017-4560-a887-bd1305b826a5
059444d4-a931-4304-85c9-2c2ad02082a6	American Battery Technology Company	65d0e4a9-d017-4560-a887-bd1305b826a5
965b7a1c-9b2b-4a3f-b24a-591ec3a00a83	AbbVie Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
908ebf16-38c9-4403-90a2-d8a2c0fcbdfc	AbCellera Biologics Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f80efeb9-2ca7-4f36-8258-f0065420c9a5	Abeona Therapeutics Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5427f1d4-e28c-4e07-9c45-3457b9b3a083	Able View Global Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
402a4a84-53ac-4f9c-81e4-09dd61c39b81	Airbnb, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7b95b1d9-07cd-46ec-8ab7-6900708e5886	Acumen Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5bddcee6-b227-47e7-b034-42e085fc766f	Absci Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3e09bce3-a3c5-40ed-b515-11437dadf4a4	American Bitcoin Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
36516f2c-005a-4109-acd2-073274a995ac	Abits Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
46ebcbbb-3056-44c2-a779-9812fa875a3a	Arbutus Biopharma Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
65c604fa-4607-4053-bf54-02225ad3d534	ABVC BioPharma, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b5837594-a67a-4a15-bf05-f75849d53cc7	ABIVAX Société Anonyme	65d0e4a9-d017-4560-a887-bd1305b826a5
00caa2d9-2fb5-4b16-abda-a2fead07f18f	Averin Capital Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
9c2caa58-ca99-4167-ae43-6db757b512fd	Acadia Pharmaceuticals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7c044446-d3b8-41ce-81af-68735a9290e4	Aurora Cannabis Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
971759b9-59c8-4ee2-a4be-210f697ba4e9	Acco Group Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
b590ae78-4127-4321-acd3-c6a194383998	Accelevation Holdings Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
fbbcdf7e-62ba-44d8-a3de-45920ab1b134	ProFrac Holding Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
f896e6b8-bc36-4835-aa71-eb8e3608b7d2	Adicet Bio, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
53b99929-39ee-436c-acff-156d149c6ee0	Acorn Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ba945c59-75ea-407a-8712-00b51f12114c	ACP Holdings Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
73852a69-3ca4-40fd-9d48-f36e421b2697	Arch Capital Group Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
c2eb2c4b-bc07-4c06-8d33-6653344bbbdf	Acadia Healthcare Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
41df625d-2f71-42ca-8be4-894aa6a5b06f	American Coastal Insurance Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c10f596b-de24-4628-9e5d-59edc6b0bc61	AC Immune SA	65d0e4a9-d017-4560-a887-bd1305b826a5
bc258126-9508-448d-b397-98e92f9da39a	ACI Worldwide, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8a62ae78-f12e-46d7-a35d-c024d98b035d	Axcelis Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ff784fc7-8eb1-48b4-833b-6bfb9da03776	ACM Research, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
775c31ad-bb45-4ab8-acc8-fed9c280930c	Accenture plc	65d0e4a9-d017-4560-a887-bd1305b826a5
99529028-9ffd-454d-89bb-be5f9ff239d7	ACNB Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
cf0b9aa3-8d37-4a67-8bad-9fe88aed3df7	Ascent Industries Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
0919d984-1336-4682-b631-1c90cf6f2251	Alpha Cognition Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b651cece-b794-4629-a0a6-4d109a3d5e91	Aclarion, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
37e49be1-d6b3-46a4-b2dc-bd66d745220e	Aclaris Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2cf698ae-1ab9-43b6-826d-c1839279ecca	Acrivon Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bf4d2537-1df3-4af0-bb19-5ed3761f241c	Enact Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
435f4b79-34a4-45e1-9809-5b5da6b9f563	Acacia Research Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
669326d1-5a77-4216-84bf-4e0b8f61a559	Actuate Therapeutics, Inc. Common stock	65d0e4a9-d017-4560-a887-bd1305b826a5
7bb0340d-e099-4a56-af17-c55e0382f5a5	Acurx Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3a024ba-d6b7-46f3-8f07-ab9d1c355713	American Drive Acquisition Company	65d0e4a9-d017-4560-a887-bd1305b826a5
7ff23897-9f90-4298-ac34-5b395468da6b	Adagene Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e065c71d-1c0f-40cb-855b-e71108ff5864	Adamas Trust, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b56fef21-03bd-4eaf-8102-d7a32faa58b1	Adobe Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
83c77e56-e89f-4334-9e84-ddaec523853e	Advasa Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
820be2b3-1dba-4a7c-85f8-6f4064bebc73	Adeia Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
09d6abfb-65ef-407c-b0c7-ce65bc0b1d9b	Adagio Medical Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5783ba61-93b7-439d-9e8d-379835fff3c3	Analog Devices, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
73cea8c9-6ff8-4b52-b02f-1a3d042dad99	Archer-Daniels-Midland Company	65d0e4a9-d017-4560-a887-bd1305b826a5
8440b32b-b9f1-4708-abf5-3448cf38a11b	ADMA Biologics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ff9b964b-f689-4714-b30c-907fd22a7d09	Automatic Data Processing, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cccebd26-b1f8-41c1-ba90-5745ffedbce2	Adaptive Biotechnologies Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
334602c3-1991-4e6c-9a8e-ded4e88639bc	ADARx Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7378000d-26d3-4739-b3aa-db131e2541dd	ADS-TEC Energy PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
f0998da0-1819-40a0-be5d-4bc8a4ae52a6	Autodesk, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f7bb3a15-3d7d-4bb5-bf5e-97b79d4096e7	Advanced Deposition Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
199cd676-0fb4-44f7-b744-1bf3dafa298a	ADTRAN Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
755e640b-ee3f-48cf-8c5f-9324f3cd6c0d	Advantest Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0094cb64-3998-4286-bba7-a83b136cbf16	Aduro Clean Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b24682da-2344-4749-b79b-6d44047a86a2	Addus HomeCare Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
bb599884-855f-4ac0-a4ca-f02737988d34	Advantage Solutions Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d2934cda-3a08-4577-93db-3c89afab3c0a	Advanced Biomed Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3b28edd1-c073-49db-abec-026038c9ac02	Adways Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8722a4d7-9c89-44e8-b791-50c0fdbecbbb	Addex Therapeutics Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
589069a2-a46c-47e6-8138-2d4b011c6e72	Activate Energy Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
34027e2e-5bea-495e-a8e3-a4b596e984bb	Aebi Schmidt Holding AG	65d0e4a9-d017-4560-a887-bd1305b826a5
8626b68a-f129-471f-b559-92ea7cab4ee2	Anfield Energy Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e3ed5717-d86b-462d-9db5-a20b82d80573	Ameren Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f99f9fda-1324-4d81-96bd-f513bdaf7475	Antelope Enterprise Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
1463f050-16bc-47e9-bc95-d5601cea8e6b	Aehr Test Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
64cff34d-8e42-4779-b2d3-0dd8b02df0cf	Alset Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
31f4de94-708e-488d-817e-3a94ec0d1ed1	Advanced Energy Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
07d09e05-7319-4bda-9620-4d8808223081	Aethlon Medical, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f99a7959-2907-4305-be0a-5cc2c6f6ee88	Alliance Entertainment Holding Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
9aca8506-d145-4f46-ae4f-0b35b3cfde9c	American Electric Power Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
809d59b0-332d-47b8-a81b-8e32b9055a7a	Aeries Technology, Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
af6e98bb-8370-4b18-a8ac-881e5a0b89ce	The AES Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
7bf1da9b-6bc1-479f-b55f-ba400b78acc2	Aeon Acquisition I Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
d7d36402-b741-4fbd-b1b2-89099ce6afb3	Aetherion Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
33e3bd3e-30d2-4c8d-a0c0-576b1f39a19d	Active Energy Group Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
93d79162-d703-48a9-9da6-7793c9c6b9d5	Atomic Eagle Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
1141d989-108a-4a0c-a869-7b67a7564e2b	Aeva Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
880badbe-b40e-4668-b9a6-91486b32a285	AudioEye, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d1ab9d50-f6da-4b16-8172-716c0b970a5a	Advanced Flower Capital Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3855fea-9c16-46fe-8177-034b7011b42f	Agfa-Gevaert NV	65d0e4a9-d017-4560-a887-bd1305b826a5
f2e9a879-4864-4de0-a0a5-5a662fde2e55	Aimei Health Technology Co., Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
756780da-ff4a-40c9-909f-853404cb01fc	Aflac Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
15be9d8c-85da-4650-95cd-194008fd6497	Forafric Global PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
ae74f1d0-0a09-4c91-88a2-6ae1881d19b1	Affirm Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7638f6af-2499-4d09-84e5-e7f71f9f233d	Afya Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
7f4f26cb-971c-4898-b06b-2aac301b6188	Agencia Comercial Spirits Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
93c1bf2a-6d1d-4888-86c1-fe0a9b106475	Agenus Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
24e3b5a2-7757-431e-8c83-ef96f2278146	AGH	65d0e4a9-d017-4560-a887-bd1305b826a5
818f6237-8700-452d-9c66-73173f9e1810	Agios Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f060246d-456c-4164-8731-c8d9bf442af2	Agility Robotics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
741ee8ec-949c-484c-aab3-42a7f1a60814	AgomAb Therapeutics NV	65d0e4a9-d017-4560-a887-bd1305b826a5
0bfe4d39-f88f-474c-a7a2-d40efcfb2059	AGM Group Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c797aafe-b0e5-4ae7-a1bc-b8651f4abcd8	AGNC Investment Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
278118cc-170f-4fff-ac91-5f628f8d2cab	AGNT, Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
7058765b-74b3-4738-9180-b01383a1c001	Axe Compute Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
054a623a-b343-4e2c-9f3e-539b849e0188	Agroz Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9f8bf41a-0547-4604-8464-8c2090ecb55a	Agilysys, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d37276d4-651b-4468-82c3-05867a941f85	AdaptHealth Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
3ccf87d6-0f49-48b5-8b84-63e583307722	Akso Health Group	65d0e4a9-d017-4560-a887-bd1305b826a5
c22dfe91-a635-4ecd-ae29-80085bbe8296	Ambitions Enterprise Management Co. L.L.C	65d0e4a9-d017-4560-a887-bd1305b826a5
e13e3301-6bed-4ed0-9188-b003d5a9e099	AIAI Holdings Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
31810c93-82f6-444a-b70c-a7dd29e2b786	Bitzero Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bec50eb8-0d89-4ba5-9a5d-40c6fcbd27e1	20/20 Biolabs, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
757360d5-e1a1-4eaf-829d-73753c8ba94e	All In FutureTech Alliance Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f2ab85cc-2c32-41ea-bfe2-314ea23ae8ca	AI Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d380859c-517b-464f-9dbe-c19ab6a07165	Firefly Neuroscience, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1465d9ca-d0ed-4ad4-ae60-a3d8b2154559	AIFU Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f0276a59-31d1-4f88-a56c-c253a26f6dc1	American International Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cfb27a38-e675-4ffc-ad89-5aa4c17bf320	Robo.ai Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d33f8294-60b2-4a92-a638-763a4f6d5b63	AIR Global PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
8879057f-67f6-4ae4-8c46-bb0d299b2f9d	Ainos, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b2af700a-9b8b-4418-859b-2c43262293eb	Aimia Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6911e535-c971-4d3e-aa5e-4a4e037c9077	Virtus Artificial Intelligence & Technology Opportunities Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
c86b6768-3cb7-4d5b-b5a2-e8d1a2a18422	AI OKTO CORP.	65d0e4a9-d017-4560-a887-bd1305b826a5
e194c146-182f-4b49-9372-089aa3529e44	AIOS Tech Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4fc9a3b1-9119-41d2-bb4d-9ea8a7e1d1cf	PowerFleet, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
523f5acc-52d8-458f-bc28-da374f1a0143	Arteris, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6f4095aa-8877-40b9-91bf-0d30fdb15f89	reAlpha Tech Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
3208849b-7163-4d56-90a5-486b7e756995	Airgain, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d05a31d7-40fe-4d37-9c33-a414a33e1214	AirJoule Technologies Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c0981961-48f4-4b4b-9a3a-7527fe5b0e23	AIRO Group Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
abf85539-0bb3-4b58-a9bd-a52eae0452d1	AirSculpt Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
75c69b70-fb15-4ab7-9b01-471ed0536e78	Air T, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4a84cf47-19a2-4901-9025-fb87791caec3	Airship AI Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9c280147-68be-4c16-b29a-64065af73086	Xiao-I Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e563018b-b3a9-44ca-b527-009b0cd2e398	Assurant, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9bfc9acc-e7d6-4ad9-ada7-f42917ec92f1	Arthur J. Gallagher & Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
b0bd1693-804e-41db-a638-80f8f4398a31	Akamai Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d1d4deaa-0b0c-431c-9a58-2c3f3134e889	Akanda Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
75550207-9234-4ea8-b567-3b5b4660f66e	Akebia Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
751b2eb0-1773-40cc-a05a-5c69d7343f14	Aon plc	65d0e4a9-d017-4560-a887-bd1305b826a5
c6bd1392-9f59-4ca4-b8d6-61a2c54b76f6	Aktis Oncology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0206488a-2519-47dc-9e6b-9b394c602a4c	Akari Therapeutics, Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
1e23ed35-de46-4a38-8b23-68a6e01ae60c	Astera Labs, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
09aff85f-e9eb-4e77-93af-30e154213776	Alarum Technologies Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
8a0a5f0a-5272-40ea-8e49-b2baf354d9e5	Albemarle Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8c752441-7ed0-4f66-98ed-d6f899720f49	Alico, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
72e7e233-d7d0-431d-b5cf-1bde08fd97d1	Aldeyra Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
67fee020-5cb9-4d61-b02b-a0a759eddbf6	Alector, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4ff3bd7a-a8e7-4640-9573-314086f867ae	Centurion Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
9933305a-ec99-4f68-9e23-68c4c5ba95c0	Allegro MicroSystems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7e3b2fd1-cb99-4ba3-9dd2-92062c5cd451	Align Technology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd6110f2-a84a-447a-8090-77226e189d49	Aligos Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ca29d1dd-d6f0-49fb-b2f2-16f8f190640c	Allegiant Travel Company	65d0e4a9-d017-4560-a887-bd1305b826a5
efeb8f91-1351-4cea-92d1-21f4b98ac696	Alignment Healthcare, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
df52078b-683f-436a-b294-f6b4361c9ffa	Goodvision AI Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
86228813-585d-4afc-98c0-34f79d793558	Alkermes plc	65d0e4a9-d017-4560-a887-bd1305b826a5
a2e995ca-ea28-4811-aab8-6520cea90f1d	Alkami Technology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
59f59a8a-0220-40ae-8b9f-5148bf7c3844	The Allstate Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
fe959111-30fd-4133-b247-9a4557f5cfd7	Allegion plc	65d0e4a9-d017-4560-a887-bd1305b826a5
3ba4a2a2-4801-4f8f-b5f6-308bdef799e6	Allogene Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
978f9134-2317-4fd0-b0cc-0b45bd5bae4d	Allarity Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2d791362-3f1b-4805-b4e4-bf9322a8e01b	Allot Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
8988b5de-fd2f-4e26-84e0-dd4193c02f57	Almonty Industries Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
63bc857c-4642-49ab-9b5f-01200c0bf8b9	Alamar Biosciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0d5c2c4b-0743-424c-9f85-5b183039f7ce	Alumis Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
910f86fd-357d-40ab-aaea-2024b6cba4f6	Aeluma, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
76236463-9921-41de-a25e-ed0ec12b7e56	Allient Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1157f38a-f36b-42a7-9cf4-cd1a52fb8a02	Alnylam Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8f75c9b5-dd9a-4f4b-beed-71629d2133b0	Aldabra 4 Liquidity Opportunity Vehicle, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3e07880d-8af3-4fab-aebf-43e88fe183d5	REalloys Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d9d65888-0383-452d-bfec-c726d3cd6804	Alpha Compute Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
e9ef477b-8af5-44bf-928b-7bfed6406e10	Alps Group Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
cd105a0a-6378-4ea9-9ce8-fcd9624c3305	Alpex Acquisition Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
83a33e02-a268-458d-9f2c-f31f684b5d0a	Alarm.com Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
08ab087f-1417-414f-a69a-a90635beacea	Alerus Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0aec1994-0ea4-4b60-a0fa-8ccf548526c4	Alpha Star Acquisition Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c19ac4a1-86fe-4a04-a9d8-7d5798abbd80	Altimmune, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0828632c-5df4-46f1-8402-4a0f03d3b2c2	AlTi Global, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0634254f-754b-4f42-8302-aec7d52e4afa	Alto Ingredients, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
175f6969-8381-43b8-9a1c-11c42ba1aae1	Alvotech	65d0e4a9-d017-4560-a887-bd1305b826a5
b8c1f6cc-0ca8-4662-a79c-3e317cb9de46	ALX Oncology Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
761d7699-ce4b-41fd-8d60-b0e1f23825b8	Alzamend Neuro, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fba01ac8-6fc0-4b79-9c78-c729e939663a	Antero Midstream Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
988788bc-2e76-4dfb-be90-6d4b1b4feab2	AMR Resources Acquisition Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
43ac8327-667a-46ec-8cd0-437208b30bf9	Amalgamated Financial Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
c6bddec5-bf4a-4b1c-b33d-ca7fbcdb6eaf	Amanat Acquisition Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
0171dc66-a4d8-4b97-b718-b661a9c3e4a9	Applied Materials, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3b1e3d7d-dd42-4359-b708-0b288c16f6f1	Ambarella, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
99bb8a8e-e0a7-481f-b1f0-b93a0d36f8b9	Ambu A/S	65d0e4a9-d017-4560-a887-bd1305b826a5
02419afb-88f8-4c1c-b337-d0f21c170143	Amber International Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
90b25392-2178-46da-88bd-a42ccf2f5842	Amcor plc	65d0e4a9-d017-4560-a887-bd1305b826a5
99a0c64b-cac0-4d37-bfee-c909aab46751	AMC Robotics Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
54065eb7-d866-40c9-b5fa-f0a43c906474	AMC Global Media Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3870fed-7a4f-44bb-a858-a270b88aeb3d	Advanced Micro Devices, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
373aa058-4c83-478a-af7c-fed8b8347050	AMETEK, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7f4df967-234f-49cf-b934-c6a5199d0e1f	Amgen Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1e6a8dd0-ba41-4fdb-ac8e-b106d086fcc3	Admiral Group plc	65d0e4a9-d017-4560-a887-bd1305b826a5
1ac36bcf-0e39-4207-9f14-466a4f9b22b3	American International Holdings Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
81e1b6a9-146d-4101-8976-56172bedbbe4	Autonomix Medical, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
960e08e2-7988-4a46-aaac-79c36d96910b	Amkor Technology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c6068259-643d-4156-8df3-69a44bc1fa59	Amylyx Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
21088d17-58a9-4118-ac76-ad950f796c4c	Alpha Modus Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
af15786f-77ee-420a-9942-8809eb57381e	Ameriprise Financial, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e74fe407-3aaa-480e-b692-465a574dfb2b	AmpliTech Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
862c3a72-dde3-4032-a2c8-e1042469c1f4	Amphastar Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a153cdc7-ce5c-4f3f-8d9d-092ef436d98f	Amplitude, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f7fa5207-bdfa-4402-b46f-8f69190fa448	Amarin Corporation plc	65d0e4a9-d017-4560-a887-bd1305b826a5
5d94221b-5178-4ded-a19e-3f776446a418	Amaero Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0d72513c-3a96-4b5d-984d-51b7ca84f899	Amneal Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8b3c74c8-4b9e-4056-ba1f-03bef1d29940	American Superconductor Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d56d2dac-d004-442a-a220-94335e98f9dc	AMERISAFE, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
231ddbc1-f513-4794-b7c3-a208c87ccbae	AMASS Brands, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ca90148a-80d9-4887-8fab-d456ebf0c6c5	Amesite Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
855e431f-8294-483e-80b9-2536a5d2cddd	American Tower Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
24d07980-ef09-4ba3-b2ec-a43460e9aa93	Aemetis, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
79c60f1e-9290-4676-8a76-2835ccfbf73e	América Móvil, S.A.B. de C.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
1f2b8e94-6f3f-4ff9-b9a2-b5e7454cff2d	Amazon.com, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c033cc3d-7026-41ff-822a-ec7d1e813240	AutoNation, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
871347d6-903d-4183-8220-d410ab3b1e76	AnaptysBio, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
523688a2-c4f3-4d0e-8208-21823d5e99d6	The Andersons, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4a216dc1-0d84-4c36-b6bf-fa7f6ac8e61c	Arista Networks, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2970c9d0-9019-4c4a-8191-5f58e64fdb34	Anghami Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5d1492a6-e6c8-4c8e-8860-4a06186105ae	Angi Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
269ab48e-6dc1-4280-9edd-e7f724183466	AngioDynamics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5a029720-8d1f-4e08-a7a3-b0e19efe0744	Anika Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2c7c6e11-99df-41b5-a79e-110814d7a4c2	ANI Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c76c73f7-4032-4d15-b75a-dd776232379a	Anixa Biosciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3842ded-fab3-40cb-945d-157f3d612d34	Adlai Nortye Group Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
a9ccb65b-157d-4b61-85ae-35464599e494	AleAnna, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3744dd8c-6038-495e-9232-ba9738afc19f	Annexon, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fe850435-b614-4c31-9ae8-cd38a29d2b65	Rich Sparkle Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
3f0e6be1-88a3-499b-b316-fff21bebc228	Anthropic, PBC	65d0e4a9-d017-4560-a887-bd1305b826a5
5bec3e11-ceda-4a79-993c-b470316f755f	Antalpha Platform Holding Compa	65d0e4a9-d017-4560-a887-bd1305b826a5
4fd7bcdf-a581-453f-8414-76cdd68b1c5c	AN2 Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
abf76196-3ed7-49ae-9bd0-592c84b5ce58	American Oriental Bioengineering, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1dc57135-d93b-4ee3-8cba-aa7ce41b8cb6	A. O. Smith Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d25c583a-5ce6-4e5d-8813-f5ec3449f54c	Alpha and Omega Semiconductor Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
d9b7a39e-1690-4774-b994-b7358ba98e3a	American Outdoor Brands, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
84d50c44-053a-4b15-9173-454fad6ef1ef	Ampco-Pittsburgh Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
28c4b530-61d4-4396-9316-a8d3942bed11	APA Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
4b4bdc53-3ff5-43cc-a705-918be2e60322	StoneBridge Acquisition II Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
85ce7fa1-b9da-4d0d-ac36-3c095cb5f865	ARKO Petroleum Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
35a8d83e-806f-446d-ad61-e54a9a1c62e8	Air Products and Chemicals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
eb448b39-21dc-407c-89cb-74dc90c47715	American Public Education, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2d4b638d-db98-4d12-bc18-727b16b86f4d	Amphenol Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
46c9298e-37cb-463d-8618-c1046e956f25	Applied Digital Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
26183682-7ba4-4c55-903a-1fd7426b5d5b	Apple Hospitality REIT, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
057d2149-5cba-4091-9e80-cc76d2baee43	Apollomics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e2da35d0-515c-405c-b73a-1a43ec903457	AmperCap Acquisition Company	65d0e4a9-d017-4560-a887-bd1305b826a5
9a16e968-9945-4043-b0d1-684f5dcff4b6	Apnimed, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bc599dc8-a643-4b27-a0c4-57e2e6842e84	Northmark Metals Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
4311d45e-32cc-4c76-81a4-e1d705bc8872	Apollo Global Management, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9a801842-8e6f-43c8-aba8-b8af9e3236bf	Apogee Enterprises, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6f627ce4-85b7-4806-99f7-fead821a18da	AppLovin Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8dec462f-b955-4598-86a2-bc07043fd061	AppFolio, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
be00a6e1-150e-4cd6-9f7a-4f051f16cfd6	Appian Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
147158b0-da27-4044-a23e-27fc1d711fa8	Digital Turbine, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4c96a5ca-cbbf-416f-af46-c3890b9dd462	Aprea Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2a3b0b80-03b0-45bd-8125-9b52701822b5	Aptiv PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
ee5a50f5-c5c1-4e4c-bfe0-3d8a54078a69	Aperture AC	65d0e4a9-d017-4560-a887-bd1305b826a5
2e783a97-92f3-4897-8e4b-271953e77229	Aptevo Therapeutics Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
75109127-c59f-4ac0-8ce1-92d36522fde3	Asia Pacific Wire & Cable Corporation Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
1d4655ba-5ff1-4e00-ad6f-e3773065401b	Apex Critical Metals Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
c6061838-bcdb-44ca-8f78-738cf69e5ac8	Apex Treasury Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0e3803c4-dc06-4e34-b835-55fd7a404da6	Apyx Medical Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
97ef2d5d-8b48-48f8-8078-799a1cf037a8	AquaBounty Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8cedf2ce-4277-464b-bbab-10e059a8aa2e	Aqua Metals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0fe6a2d9-1d52-4425-8c2d-abb300f10a6f	Aquestive Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f22878d4-1691-4899-ab00-dd785d3a6de0	Arrive AI Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9d4af3c4-683a-4275-9e1d-175a1844b1c0	Accuray Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
8e1cbc51-5cc4-4d41-a55a-0ca8c3b347d6	ARB IOT Group Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
303a089d-a516-4a7f-985e-9f65b077ee83	Arbe Robotics Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
e4c9bc87-e0a2-4ce4-9deb-bae6bd4b6c70	Argo Blockchain plc	65d0e4a9-d017-4560-a887-bd1305b826a5
97b29ff2-c1ee-4728-9152-061bc24f6ced	ArcBest Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
20328a21-7826-45d2-b1a0-0cc5b3b5bfc7	Archimedes Tech SPAC Partners III Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
2494aad4-c7a6-465e-9b91-fbb8f63b8ba8	ARC Group Acquisition I Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
b33eff83-44b6-4fdd-854f-d9117ca6ed40	Arcturus Therapeutics Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e7e7cff3-6177-41fc-a646-0cb3b21cfb58	Ardelyx, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b6d4d268-3b66-4e5e-bb7b-2963a7323cca	Alexandria Real Estate Equities, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8d65c265-2b46-4ffb-b0e6-f0d203679d92	American Resources Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
51991e7d-be85-4f32-b26c-004ed4fbe4de	Ares Management Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
aff6cec1-f2db-4eed-88e5-e4aed6cb8948	argenx SE	65d0e4a9-d017-4560-a887-bd1305b826a5
13d84d49-9459-450c-b6ba-9cca625fcfa9	Arhaus, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
479995d9-b6dc-4c53-8d52-ba7c73c19e1a	Arko Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
ae7c49e5-e44b-4ac9-b2bd-dee7aae147e7	Ark Restaurants Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
a328982f-d034-46a1-928f-2e8b236536d5	Arm Holdings plc	65d0e4a9-d017-4560-a887-bd1305b826a5
5b491f93-3c24-47b9-957f-4008e2083d83	Arrow Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0b5aa1fc-c5ce-4721-ab28-a42ec4d32143	Arq, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2c1afb45-0894-4174-bfbb-9551774d651f	Arqit Quantum Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0fb37a0a-90eb-4512-947f-d2918794d7b9	Arcutis Biotherapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
49775e9e-1773-4df1-a791-dde082d9414b	ARMOUR Residential REIT, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1ff5811d-80ae-4d56-8a8f-b7eacdeab073	Array Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
566acef1-5db4-4c4c-aa58-a88c11a5e51e	Art Technology Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
e8b0aa69-047f-475d-b34d-6ad49a695b6d	Artelo Biosciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aa320f1d-00a3-4067-ae8e-1dcb32582e8a	Associated Banc-Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
39b2a944-bbd4-419a-b54b-1b465308b3e1	Actelis Networks, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
903995b9-fbc9-4ffd-8ac7-f169d40e584d	Anterix Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d6292f48-a5b6-473c-a0c7-d19a8905e62f	AltaGas Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
b5a55ec6-e790-4635-8334-b88a606e990c	Atmos Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
da4b2453-e090-435d-81e3-7b04476a55ff	Atento S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
e1437799-3856-42fd-9c4c-4ab38a0d5bf8	Altius Minerals Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b148bfcd-6041-45f3-a139-18c89768c67c	Aura Minerals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1f5039e8-69b9-4758-a88b-baacb9de086d	Attune RTD, Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
19fac1b6-f4a4-4792-8327-b368e96cffd5	AvalonBay Communities Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
81c70a0c-14a3-406c-b6b0-715a4fad90ff	Broadcom Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3b47f527-e5fb-414c-813d-cc3476fdc966	Ackermans & Van Haaren NV	65d0e4a9-d017-4560-a887-bd1305b826a5
d2fcb8b6-e38a-40dd-8e32-9d7fae64dabc	Anteris Technologies Global Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
b48f87c3-ba82-4a20-8a10-4a4f4af80495	Avery Dennison Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
a9ae44ef-ffa3-47f7-a4f4-2d5313b6b272	AllianceBernstein Global High Income Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
8a9860b0-0c5c-47ef-bff1-b23e6a6d7527	AERWINS Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
24b1e552-edce-4fd8-baae-db9be1224234	American Water Works Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aa6b4fe9-530f-47f9-a8f8-b1fa58c1c4be	Axon Enterprise, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3e6b0877-5959-400f-9db4-c25af1bcc74d	American Express Company	65d0e4a9-d017-4560-a887-bd1305b826a5
bf0ae14a-1470-4ead-9759-e0da18b086c1	Aya Gold & Silver Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
16543ead-ab25-422d-930c-75df43a14ef0	AstraZeneca PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
d04b2ae7-9f36-428d-baa4-9d675b504989	AutoZone, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b0b14fbe-cb5d-4dd2-9c9a-974f3a08c781	Barrick Mining Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6910c369-642d-4269-b79a-d92e32d428be	The Boeing Company	65d0e4a9-d017-4560-a887-bd1305b826a5
55a911f6-64da-4ed2-aa19-93936c6ae4a7	Alibaba Group Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
f924b39a-0285-4c58-a44e-c6614591f823	Bank of America Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ffc803d1-1095-4cda-8741-bf49988d0b48	Blue Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
bb630d39-ba47-44ca-b957-4e6f7b3fb9ad	Ball Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f5907130-9903-436e-8990-030df468dcd2	Baxter International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e23a0139-4e34-4150-8004-e82a22d3e61e	Beasley Broadcast Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7c9b6d69-7551-4688-943f-cf94b7c26c11	Beta Bionics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
53abf96c-af06-470f-9c7a-90d31dad0827	Best Buy Co., Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
51b1651e-a152-44c4-8476-c32d868ce5c5	BCE Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
25dbfad3-7584-474c-b340-06e6a6bd591a	The Brink's Company	65d0e4a9-d017-4560-a887-bd1305b826a5
af253c86-3f19-4dc7-8710-e548a869fcd2	Becton, Dickinson and Company	65d0e4a9-d017-4560-a887-bd1305b826a5
b18ca688-185b-4238-8591-48540f0decfb	Bloom Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f377070e-985b-414c-bd25-348c80439143	Bold Eagle Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
47b6ec4a-c553-4f38-bc1d-63029e9533aa	Beam Therapeutics Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4cdb0fbc-3dd0-4d69-b9ee-bbaca47edcd3	HeartBeam, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
363605d1-7534-4443-bb30-c26d5a18d9d5	Franklin Templeton Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
38d805d0-f3d0-4a9a-bd3d-45ca1a4993b8	Brookfield BRP Holdings (Canada	65d0e4a9-d017-4560-a887-bd1305b826a5
64da5def-de51-458a-af24-e98c575b4a45	Brown-Forman Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
665571ea-c4b1-4d60-b8e3-a88a608bd069	Bread Financial Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1bb514cb-18cd-447a-ab80-58d4738919d6	BlueFlare, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ac1a817a-ff90-4e0a-b2a7-423ebb4e0f44	Bunge Global SA	65d0e4a9-d017-4560-a887-bd1305b826a5
40e1913a-9619-4436-a2fd-26094bedbd85	Blackstone Strategic Credit 2027 Term Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
0e13eeee-3ade-41ac-917a-c97ab101f33d	BioNexus Gene Lab Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
750d1678-8c87-4d0d-a384-9a0395d67bf6	Biglari Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
44bbb220-b612-4c47-af71-2d53d253eabf	Benchmark Holdings plc	65d0e4a9-d017-4560-a887-bd1305b826a5
56a4b963-594d-4c14-81a6-0204ca65bf45	Biogen Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
61fb1f67-4b5a-43d4-83fa-1faf0fadc926	BIMI Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6ec609dc-6e56-4c22-a831-723fccd7c4e4	Instinct Bio Technical Company Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
78a5a7bb-dc7d-4ea3-a057-df79e0247c48	BioSyent Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d0e465c2-e2ca-4029-a7bb-6f5ccff72415	BlackRock Multi-Sector Income Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
7a768d1f-23d4-4d52-9dbc-23f5e6cb5e27	Bitcoin Infrastructure Acquisition Corp Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
7320542b-de25-4d07-9986-6cea768a4de5	Booking Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
627682ec-8440-433c-9602-883963da1842	Baker Hughes Company	65d0e4a9-d017-4560-a887-bd1305b826a5
dab05ea2-6b4b-44c0-a658-59cd4da894c1	Erste Bank Polska S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
1fe7ad17-35cc-4726-afed-4f6542dbd7a0	BlackLine, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
35d32244-25aa-45e7-a238-b83db48ec89e	Builders FirstSource, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
08626d6a-584f-437b-ae26-838370042393	Baillie Gifford US Growth Trust PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
0f19426d-d5f4-4863-9531-f37855a0ffb3	BlackRock, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f385f88f-f28e-4766-aa0b-74ea06831ecf	BioMarin Pharmaceutical Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6c0ebc96-b51d-4dde-b207-6ee2768b8e93	Bristol-Myers Squibb Company	65d0e4a9-d017-4560-a887-bd1305b826a5
704bc0b0-c285-419f-9879-b57fd4121ceb	Bonheur ASA	65d0e4a9-d017-4560-a887-bd1305b826a5
ae7ca19f-2415-4240-94cb-d43155cfe957	The Bank of New York Mellon Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
75e520b3-e7a9-40f1-b866-cd53f8996786	Boundless Bio, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0e2832b7-9675-4121-b610-e1e274078630	BP p.l.c.	65d0e4a9-d017-4560-a887-bd1305b826a5
d6180b6a-2e07-4594-90e7-edd41ff29637	Princeton Bancorp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c0c9423f-0dc2-4a5c-b50c-23b8d3df4b6e	Broadridge Financial Solutions, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4defaa6a-3d8f-4cb0-addb-c9532bacffdf	BAUER Aktiengesellschaft	65d0e4a9-d017-4560-a887-bd1305b826a5
3365a27d-b8f1-4365-a0ec-d7226b08876d	Braxia Scientific Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
4f081c0e-7eeb-4f23-ba83-3c215cdb2d5f	BioArctic AB (publ)	65d0e4a9-d017-4560-a887-bd1305b826a5
6fc7b7e2-986a-4f90-8cfa-52d848bb8246	Magna Terra Minerals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
88bd09aa-e7b2-4833-a8dd-70b2c9f57bc7	Berkshire Hathaway Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6ff7e583-25a2-4fb1-afa4-d928f87e6eeb	Brown & Brown, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8845f159-f6ba-4680-88f0-74587c33a1f5	Brooge Energy Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
293a0953-1f2f-438d-a3f9-22844f6ae133	Barry Callebaut AG	65d0e4a9-d017-4560-a887-bd1305b826a5
56506a55-d0c7-4b5f-ae2a-28a059383926	Brother Industries, Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
17ff6a2e-80fd-4187-aa14-d41e0ac41a89	B&R Technology Merger Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
2c41170b-503d-4653-9497-f3a8cff2207c	BEST SPAC I Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
96be0d9f-6956-45a8-86d1-dc770c0bb11e	Boston Scientific Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ee6e4aa8-5ddd-440c-aab4-197ba8a1c492	BTQ Technologies Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
fa6246d5-3ef6-4047-89b0-41b041325ad5	Betsson AB (publ)	65d0e4a9-d017-4560-a887-bd1305b826a5
eccca067-e7e2-4d90-b858-21b711025724	BUC	65d0e4a9-d017-4560-a887-bd1305b826a5
ba1091ee-db2f-4a1c-91f1-dfdaf0f5b532	Butler National Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
50052aee-7d35-49a9-b673-f1952c4a38c0	Bellavista Resources Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
470f607c-a664-429c-8c3a-fcfa06c32842	Blackstone Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
802866fa-58da-47bd-a09b-d7153f82ab73	BXP, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e49dcfa2-5b2f-4f92-bbab-e1ea33b15046	Bunzl plc	65d0e4a9-d017-4560-a887-bd1305b826a5
091f9fa9-ef6e-4a25-befa-6d89608603dc	Blubuzzard, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
98f2df5a-3a76-4590-9b8e-7174db7099cc	Citigroup Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9e3066a5-ed1b-4120-848f-124e85a19000	Corporación América Airports S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
4564b044-ec0a-4bcd-858f-1cb6180e6af8	Conagra Brands, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
85ec0313-4704-4c58-b2c5-ebefaaaf28dd	Cardinal Health, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
decb12e9-148e-4a2d-96c5-2f3ecacb7eb2	California International Bank, N.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
60893e96-ca4b-4481-a0ac-b2d37c91d88c	Carrier Global Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
655e931a-64a2-40a1-bc25-7f9b85a5894b	Casey's General Stores, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
34475270-6b6f-4025-82d5-66851438783a	Caterpillar Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
257d87ba-7698-4de8-bef5-7db929f4647b	Catalyst Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
9ae21ab4-36b4-4a43-87a8-bd50aec1ea97	Chubb Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
8d12544b-8afd-465f-9d5a-aa2a850e7e88	Cobalt Blue Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
959ad1b9-5de8-4bfe-962e-9f6c7c555486	Mersen S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
bc5e7339-0ab0-4307-b4f9-3fa809417815	Cboe Global Markets, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1a2e1167-5ce0-4fc5-9be9-f5ff8a61802a	CBRE Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5f382a4f-abb4-4415-b90e-1b24eb5f1804	Cerebras Systems Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e35f0d32-d29e-4baa-bee5-8c45acbfbba1	Crown Castle Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
afd13903-4a8a-4a32-a872-d753f192d5b4	Carnival Corporation Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
8fa7e0fa-7f73-4b8b-ba4c-abfd068b60b4	Capcom Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
30fe324b-cbcc-435e-9e49-1845a0952496	Cadence Design Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7f6951bf-8f07-4732-b7f9-fe3784069cb2	CDW Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b13a0aa9-9d9b-4a02-8100-9d16c393271b	Constellation Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
bb79e565-0a9c-4118-94e3-607dd49d4995	Cresco Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
8645bedf-d3e3-409e-9402-50d6e9618561	Cemtrex, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ea28c393-27d9-4ff8-b431-26c313edfc10	CF Industries Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
026076fa-5034-40b5-b2b6-8177331214c7	Citizens Financial Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1f27f251-a176-4ffc-a41d-7d40e58efbaa	Challenger Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
f319d67e-041d-444d-84ae-fa391afc90d4	Cognition Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9e4b8687-3ab0-4479-86a9-8ea10d140ea3	Comstock Holding Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e6574c70-c8ac-4857-941e-70f134006a86	Church & Dwight Co., Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e27f93dd-47b5-4066-b37a-089f856b5476	Chester Mining Company	65d0e4a9-d017-4560-a887-bd1305b826a5
3d0c822c-a4ad-4087-a5e9-ab10b0d592e2	Chorus Aviation Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f65ecd6c-4bab-448a-9716-1e05eabba3bf	C.H. Robinson Worldwide, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d965271f-2680-4f41-90e8-330a925981a5	Charter Communications, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9af101bb-bdbd-4423-b2d5-63136e6f728f	The Cigna Group	65d0e4a9-d017-4560-a887-bd1305b826a5
596b71d0-606c-4a1c-a446-4c28bf17bbd6	Ciena Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
a304c85b-5f08-4697-b5bb-555877618156	Cincinnati Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
855b2cbe-7b99-45cb-83a9-50872dbe2832	EUR/GBP	0db01943-12bf-4fce-92b7-92139c54eae2
2438c2ca-20bb-470b-a08b-5dd1782cd045	Colgate-Palmolive Company	65d0e4a9-d017-4560-a887-bd1305b826a5
499f3bfd-d5d2-49f9-9146-0a46e2642faa	China Longyuan Power Group Corporation Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
901df062-8bd6-4b91-96db-1467e226c627	Celestica Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
01522283-1f0e-4669-96e6-3d07bca45366	Clever Leaves Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fbcb37be-810c-41d8-8ba1-2f466d77d375	Euro Tech Holdings Company Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
dda9f67e-a816-4cdf-8317-b967d895c2f1	The Clorox Company	65d0e4a9-d017-4560-a887-bd1305b826a5
aed41f1c-577d-4e74-98df-52cfbec8a44a	Comcast Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ecb4e1b6-bb48-4cbe-84fd-abec4a1c792f	Costamare Bulkers Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
f88ac237-eee1-4066-8dd0-cb6ae2932707	CME Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1a0a7bcd-d825-43c9-800c-a69708713718	Chipotle Mexican Grill, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
267a4ff0-d5e0-4295-a64a-eafdaec1455a	Cummins Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4bbcb66a-5380-4cd3-84d3-f98b4520403d	Costamare Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
df26e585-9678-4186-bc29-847b7c39b15b	CMS Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b9eee517-5310-4d87-9799-f7dff82ce58a	Centene Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
818a2d5c-6cf5-4735-a244-933be539925c	CNO Financial Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4e512cd5-5d99-43c6-9364-e36820124d7c	CenterPoint Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c78343b1-d2e5-4b1b-b21d-e4c2372c8a05	Mantle Minerals Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
48d012f1-4da0-4538-ba8a-af982826fe06	Capital One Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
5a029f6d-5bf7-4891-aecd-30afc6c258b8	Coherent Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
85949719-4f35-44c9-9387-92e3e4640dc7	Coinbase Global, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
50e5adc6-6ead-461a-984a-02fdba1afaed	The Cooper Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
73639c50-c22a-4ad7-b033-77f25d88b0b5	Idaho Copper Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
44c7121b-b432-49a2-82e1-d83b09d36cb3	Cencora, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cad5b9f1-70ee-4cb3-8a4d-fbaff00d5b69	Costco Wholesale Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
478d9cb0-2a3b-46e1-8495-13a213cf9f9e	Canal Capital Corporation PFD EXCH $1.30	65d0e4a9-d017-4560-a887-bd1305b826a5
00881f0f-9b4d-4b87-bdd4-016f7e1cf8c8	Cookpad Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6bb46719-406b-43ef-baa2-3fcfc2a054c2	Corpay, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
62172222-5937-46d7-8f33-301eac90f97d	Copart, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a047677d-3a6b-4a93-9a38-31235562f087	Camden Property Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
cdf4d26c-4c2f-4378-a89c-8fc96c06de4a	Crawford & Company	65d0e4a9-d017-4560-a887-bd1305b826a5
e461c0c2-305f-48bc-bd5e-eb12f200894b	Cornerstone Total Return Fund, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7f372de5-ce17-4c7a-ae12-beb9fc377c5e	CRH plc	65d0e4a9-d017-4560-a887-bd1305b826a5
f6b88dfb-caba-4014-8d03-32f3a4a32cc2	Charles River Laboratories International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c7b92311-d468-4383-860d-dd8863eb3935	Salesforce, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
23546d2e-35cf-440e-985f-6436d5ab633e	Critical Metals Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
cab4b6d1-ca0e-4a7a-a6df-0aac53c5826e	Crocs, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
14d76977-0083-4775-a697-5d9ce76627fe	Corporate Restaurant Concepts, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2a2bc2b1-fdce-43aa-87f9-234b61c4fb23	CrowdStrike Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
623c3908-de12-4383-acfd-421d932e63af	COSCIENS Biopharma Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
157c027d-7f36-4658-9301-4012b0f771b9	Cisco Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8b468eec-85bb-4f9f-9cc1-e25c05fe7e1b	CoStar Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
59cbf0bb-dcc1-4d8b-ba28-f8cc4b52a924	CSX Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
93d30eac-70a7-452d-9b85-fa2bb72e7590	ClearThink 1 Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
90828087-0cc5-44fc-959f-f5990bb72cbd	Cintas Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
20f317f4-d843-4f54-83ff-7caa24ffb62a	China Star Entertainment Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
20c98210-0943-4a31-8d4b-435bfe3afec5	Custom Truck One Source, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fa6f976e-7283-45cb-a67d-6c27079fa4a2	Cognizant Technology Solutions Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
476ca52a-7368-4c08-a7e0-5713d8bb483a	Century Next Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
dab5db89-a2f4-4db9-9be6-83a7df976355	Corteva, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bba8a075-531e-4ed0-a77f-dc2c66702a9a	Carvana Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
34bd8693-5c8e-4f53-b2e5-599bb3712a8a	CVS Health Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
2bebedb5-0b39-41e6-8e92-dcf536b69eed	Chevron Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8980650f-ad6a-497c-a7f4-2ec26ec5ba1c	ChineseWorldNet.Com Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d98401ad-ab3a-4a7c-996d-a52f917a4da4	Cycurion, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6d06aec0-3625-495b-92cd-44c440a8a7b7	Dominion Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a8602bf7-5f37-4517-812f-4fa12f32f121	Delta Air Lines, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dac0bb04-c387-4771-9914-82543fd81168	DoorDash, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
113489be-a4fe-4ebd-826c-ce33d8c8b0c2	DuPont de Nemours, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c8b77bef-c0ff-400f-986a-d7ce7796dca7	Datadog, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cdc5c69d-70ed-465d-be49-f9c5dffc4a64	Deere & Company	65d0e4a9-d017-4560-a887-bd1305b826a5
ef51b0a4-ac4e-4fd3-8562-885b48b210e0	Deckers Outdoor Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
05f26dc4-a994-411c-8a30-9f8ece83c3f0	Decisive Dividend Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
190ce328-1b96-49b2-8263-8b307e14d8c1	Dell Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
de78b000-7fc0-429f-b8d1-8afb7a48dc03	Democrasoft Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ea21d840-940a-4a17-b147-1f0cd2b84ca1	Donnelley Financial Solutions, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9c1e2f11-92e5-4ece-a7f2-a0e0e00a16f9	Dollar General Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
442b7472-2408-4f49-9ead-4aeb0de12f7f	Quest Diagnostics Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
f085e9f2-60a7-4d49-a8b9-bbd495f0cef3	D.R. Horton, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
95354c4f-7052-4b0b-aad7-d000760ec2f7	Danaher Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
23edb27b-0d49-45d4-a4f0-01d25886dcb4	DIC Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1e990a72-d09c-4c03-95b1-03af5b235afa	The Walt Disney Company	65d0e4a9-d017-4560-a887-bd1305b826a5
b6f3877c-360a-40d6-bbb0-6a84a18c8faf	AMCON Distributing Company	65d0e4a9-d017-4560-a887-bd1305b826a5
dd6e89d0-1b03-4428-8fdc-f110a4c271e3	DJI	65d0e4a9-d017-4560-a887-bd1305b826a5
5fd2a995-c22b-41cb-aec7-70ae8ef68d97	DLL	65d0e4a9-d017-4560-a887-bd1305b826a5
37307cd0-01c1-4a33-9db4-f6aaec36c17f	Digital Realty Trust, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
68f97246-6969-41bf-b11e-4070fb01bc60	Dollar Tree, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e46fbb7b-2ef4-42d6-928a-fda71e03f29a	D3 Energy Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
abc1766e-7e0e-410c-bb83-00079cd0a51d	Healthpeak Properties, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cd90fd80-ba16-47fc-9ce8-99c6ca1d7519	DOT	65d0e4a9-d017-4560-a887-bd1305b826a5
d1a19a9d-42e7-4006-ba9f-6c2c1050d9e8	Dover Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0d826e8c-ade2-46fc-af6d-07950362e18c	Dow Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ded83c75-8e3f-4ada-aae0-beb467c82690	Domino's Pizza, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0bfd717f-62cc-4a7d-beb1-955ce90f54d0	Darden Restaurants, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
338954e6-2823-4d2d-96e5-205cf85da0cc	Dr. Martens plc	65d0e4a9-d017-4560-a887-bd1305b826a5
8a639d6a-108f-4649-acba-e8826385ba5e	Bright Minds Biosciences Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
53c1713c-03d7-48d1-a9cd-3f295d235270	Disco Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d9347dcb-712c-4eab-9c9c-675518d2b82d	DTE Energy Company	65d0e4a9-d017-4560-a887-bd1305b826a5
901896fd-56a2-4e25-83b2-42919434ebda	Duke Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
7293dc47-6d2e-4a34-847b-21ac50fe4c47	DaVita Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
570831dc-2a77-4adc-91db-fa0dd4679c54	Devon Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1354fb5a-aa46-45c3-aa9a-2797106bce97	Dividend Select 15 Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
ad7529d2-aae9-412b-840a-dc62963be0f7	DexCom, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
901b37b7-2a07-427f-907c-af69eeec7d44	Eni S.p.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
e8b02976-0ea3-4a63-baa3-be55ee604c54	eBay Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
74cc869c-a9e4-4a5f-8bd4-7b95975fbd30	Eagle Point Credit Company	65d0e4a9-d017-4560-a887-bd1305b826a5
de5ef827-7a93-4ad3-847b-596b86f15269	EchoStar Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
178f68e4-f4e5-44fd-ab87-8db6cf787642	Ecolab Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cdac4707-9ef4-44ec-aa78-6fbd24cdd36c	Consolidated Edison, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
559ea40c-46f2-44aa-9ba8-b710abc59ed1	EuroDry Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
d284e5d4-5a0b-4f7c-bd5d-d7f98d49be68	Endeavour Mining plc	65d0e4a9-d017-4560-a887-bd1305b826a5
1fad3d00-e5f6-496b-bb31-f03ffb21c1c8	Euronet Worldwide, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
406ddd70-0330-4312-a4b1-4cbad212cc43	EpicQuest Education Group International Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
997b300f-eb9a-41cb-abb0-6908a0bbbeb3	Equifax Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
77043248-f7ad-47be-81e3-bd9aaba28453	Everest Group, Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
5f4d67a2-b594-4a70-9862-f9e2990bc7af	Energy 1 Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
4d6af017-d15f-4bb3-917b-05bd18f1e460	Euroholdings Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
07550546-9f1e-4f3d-9eee-245e0784984d	Edison International	65d0e4a9-d017-4560-a887-bd1305b826a5
b26413b4-0224-41ec-aad5-0c74ffda03d4	Eckert & Ziegler SE	65d0e4a9-d017-4560-a887-bd1305b826a5
a6b734b5-3c57-4d98-860e-3b88092bb41d	The Estée Lauder Companies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
68064314-85bf-412f-9bd4-b36e902638ff	Elevance Health, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cf0f1f9b-ed6e-45bb-bda5-a14e6fb9cbdb	EMCOR Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e60aa497-8cd8-407b-a077-5607bc489b03	Emerson Electric Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
cb4db894-ce7c-4f03-9b4f-1b129dd3272b	Energroup Holdings Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
728bc747-18ea-4e4b-bb60-ef9ebc5a56a5	Enservco Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
5ae42baa-2241-4ca2-a97b-c9f9e2254c1f	ESE Entertainment Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5a5686ae-e720-451c-83ba-42d9c54d729f	Enveric Biosciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
961173bb-46ef-4c4a-b181-d2f653171db4	EOG Resources, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
db964e8a-7111-4ebb-98d5-8ac1664261b5	Eaton Vance National Municipal Opportunities Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
178970ae-8e61-48c2-8d70-1d841033618b	Environmental Packaging Technologies Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
52c20c60-f7a0-4940-a369-209231a6652c	Equinix, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
605b9f71-cb74-453f-9005-89068c80173e	Equity Residential	65d0e4a9-d017-4560-a887-bd1305b826a5
1c556868-22cf-4ecd-af8a-904e3a4ecefe	EQT Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
4b6d62eb-fbd5-4a4d-ba9b-6df43187a0b5	Altamira Gold Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
1a802b15-5e87-442b-80a2-fd40a8d09db6	Allspring Multi-Sector Income Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
1a128a7d-ec7e-4157-82f7-7321857847a3	Erie Indemnity Company	65d0e4a9-d017-4560-a887-bd1305b826a5
9402d308-ecff-4f08-97aa-c96e4b2f8ed7	Eversource Energy	65d0e4a9-d017-4560-a887-bd1305b826a5
a4645b38-33a2-4928-be6d-031c137b5c89	Euroseas Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
d0553a5e-7fff-4359-91ae-02023b9c7348	Essex Property Trust, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
85f9f03d-ba55-41df-92ba-caf653bed171	Eaton Corporation plc	65d0e4a9-d017-4560-a887-bd1305b826a5
454ffb04-784e-4f1c-8e3c-f067dad15342	Entergy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
cbebed25-d307-4fad-b594-a3aeb9fac9ce	EVCO	65d0e4a9-d017-4560-a887-bd1305b826a5
9b9a84ca-2850-4ec6-892e-7781b0d79629	Evergy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5da3108d-4c68-4e75-bff0-a9d9ffbeb5ed	Evolve Royalties Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
9d72ad55-63a8-424f-a5ff-a2a98f8de4c9	Vertical Aerospace Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
c0d666ff-a81b-4c94-bed1-3c45151a3c84	Edwards Lifesciences Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f3bc795f-d240-4ec8-b926-ab5b5435623e	Exelon Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
302ca865-ea80-4ff0-86bf-84cf1142640d	Expand Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
92cf65a8-4327-45a0-8846-798906e07368	Expeditors International of Washington, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c8ef060c-c012-4d0a-b8a8-5ee2c342e2e0	Expedia Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
740ede49-0e0a-450c-a777-068d18811edd	Extra Space Storage Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f68a3502-4de3-466a-b599-8dceae815f10	EXX	65d0e4a9-d017-4560-a887-bd1305b826a5
bb5fc2c1-9b7a-4646-8978-403c5426dc99	Exyn Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6a9a3299-3850-4ad6-b645-c77a28ab2724	Ford Motor Company	65d0e4a9-d017-4560-a887-bd1305b826a5
dfd0dd9c-3412-46cf-a486-e5f5f54fa803	FACT II Acquisition Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
4f06776a-7b01-4d77-8eb6-4076c548dace	Diamondback Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b581aede-bdde-4eb3-8720-e757056402a4	Fastenal Company	65d0e4a9-d017-4560-a887-bd1305b826a5
10ecc3b2-fe9a-4051-99c2-7560282edbb5	Abrdn Asia-Pacific Income Fund Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
c1d95b65-927b-4d46-b410-9125212efc13	FuelCell Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6bf3a9bc-9d0a-43d2-9887-6fa507db3865	Freeport-McMoRan Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0c032ea5-db6c-4bca-89f6-a20cf407395d	FactSet Research Systems Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5b1e71dd-a320-4212-adce-4196e3f689ff	FedEx Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
cdc2e282-5902-4041-bbca-e3d834b9d495	FedEx Freight Holding Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
166ecd27-4bdd-45f7-a47b-1a7dc578180a	FirstEnergy Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
08d0eb21-fc69-4311-ae08-00f483e35f78	Fifth Era Acquisition Corp I	65d0e4a9-d017-4560-a887-bd1305b826a5
8f949afa-d7fd-43e6-aca2-52a44c4568cf	F5, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
afdc60e3-a5ef-4f44-9b92-9d21c5c0bdc9	Fair Isaac Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
95e5d0cb-465b-4095-ae4c-c1590e5fd62a	First National of Nebraska, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d570a434-fe9f-4102-bd9d-baa7e81d7bb3	Fidelity National Information Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b4491aba-1973-4a6c-8208-06e0e3b082c9	Fiserv, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9d59a239-3d9b-420c-8500-85f6e2cf7656	Fifth Third Bancorp	65d0e4a9-d017-4560-a887-bd1305b826a5
b23c9638-14a9-4df3-aaea-2150e7f0b6aa	Comfort Systems USA, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c1528476-fbf6-4f8f-a77f-3260917036e9	Fuji Media Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
487185e5-ce56-4c3d-9695-19190609a19e	Flex Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
7eafe51a-dc7a-44ec-af75-907657ebfc8b	Flagstar Bank, National Association	65d0e4a9-d017-4560-a887-bd1305b826a5
ba36dd77-26e1-4f1e-bac2-496f5b9b11d0	Flame Seal Products, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
75b922f0-7e58-461e-8840-b560dbc8790a	Federal Home Loan Mortgage Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
bb69d99e-66c3-4ce0-aaba-61c6ce2b032d	Funko, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
62ac93c7-f135-4877-9cfa-9cb81e2b993c	Hang Feng Technology Innovation Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
4bcb8040-ac2d-4ba2-8eeb-7b543a2de296	Fox Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
09ec8169-385c-49bf-9b21-b2609146ee14	Fraport AG	65d0e4a9-d017-4560-a887-bd1305b826a5
e2e12e7e-72b3-496b-9f45-22ff1dc9ea7a	Friedman Industries, Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
1dc8946a-c00e-49ff-b19d-24cfa463eaa8	Federal Realty Investment Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
703fe4e5-9c21-404b-9bfa-e0e07ae29b65	FS Credit Opportunities Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
20127653-447d-405d-af84-4f70b512da4e	First Solar, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bf64f01c-100f-49b8-9977-e6d842aa6eaf	FTAI Aviation Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
d9ce79f6-87af-441d-bd38-607e1dabc52f	Fortinet, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
db718f8f-0c74-47e9-a0a2-cc61f8e3bdc7	Fortive Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8c7a1b3a-2052-4f0c-8e77-d4ee490040d4	Six Flags Entertainment Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b03ad897-2fef-4eb9-aa66-ccf72f5d9d7f	Futu Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
f25b7646-5156-4999-b73e-9294102750be	Fiverr International Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
4348785c-ce15-43f9-91a5-98e148c93597	FX	65d0e4a9-d017-4560-a887-bd1305b826a5
39e685da-c8b3-4c7a-a4af-5a5e153a082c	Genpact Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
79a846b8-f9ec-4c00-8021-e9c11e1852b2	Gaia, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b5cad0c9-645e-4460-b00a-dd6840355d76	Golden Apple Oil & Gas Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e3cf4a9a-5d34-4a10-8ca1-284621dadf6e	General Dynamics Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
5d3f3c1d-825d-4811-afc0-0bb2858f60da	GoDaddy Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
410fc716-2958-419d-a08d-3a5fa1dcd88f	GoodRx Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8f62013f-b648-4c93-af12-3f0d03a1f6bf	CytoMed Therapeutics Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
d10f8b8a-8677-420e-a6fb-f763d3453d3c	EUR/INR	0db01943-12bf-4fce-92b7-92139c54eae2
3742efb8-2b74-49aa-9725-a7d3d63a5595	GE HealthCare Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b985fd08-deef-41d3-b892-1fd966598715	Gen Digital Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fb966a36-e3a2-4fa7-9565-2433e91a163a	CleanTech Alpha Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b55895f3-6f43-43d5-87d6-10179d4bb87c	GE Vernova Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6f84c28f-1310-4aa5-9b6b-5f967ea7dd2b	Gold'n Futures Mineral Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
cf10bd06-1141-450f-85aa-66ecdc4daee4	Gilead Sciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd50a9b5-0980-4d88-83d5-2b4b3b2647f1	Green Impact Partners Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ea7a8109-57b4-404a-8421-75353a8a51a9	General Mills, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ec5a5bd7-73b8-4a74-b0c5-3ee281f596b3	Globe Life Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
affd3149-4f3e-4e81-b163-fa5e70cf8fb4	Corning Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
fdb59d11-741d-42fc-813e-587514448f4c	General Motors Company	65d0e4a9-d017-4560-a887-bd1305b826a5
73bc3953-8322-444b-8865-102d3d9860b9	Genting Malaysia Berhad	65d0e4a9-d017-4560-a887-bd1305b826a5
172c2915-a9e1-4121-8db0-fb932797f18f	GMTech Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8dabe504-a057-48bc-8311-ed65959ca715	G Medical Innovations Holdings Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
f201ea98-8f47-41f3-b075-fc5992e1c167	Genprex, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
15cd4f3e-e045-4086-a8a3-c40cc681caf2	Generac Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6fca291c-c4c5-491e-87e6-a21c052eb225	Gold.com, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0600474e-bfa1-45d6-a01e-09e5467cf474	GOO	65d0e4a9-d017-4560-a887-bd1305b826a5
71e66168-028d-4354-a40f-af99d4c25f71	Alphabet Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bb48c069-b6af-4efc-8c60-5651673dfa0a	Genuine Parts Company	65d0e4a9-d017-4560-a887-bd1305b826a5
5280153e-ca30-452d-b52e-c9bc291059eb	Global Payments Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5e80d824-a90c-45ad-9cc9-5c190af4eb8e	Garmin Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
bb51cc70-83bf-452b-89b3-3dc251cb638e	The Goldman Sachs Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4e8e3e6a-6ab3-4b61-9a39-7931c186b029	Goosehead Insurance, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
41d460b1-07ce-4b54-8934-5bccefc61a92	GSR IV Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
9e0c81d4-5177-44e2-9dc3-3fb5eb7dcdc0	GT Biopharma, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d1c29a2a-55d8-472c-8f49-53588de9d41d	Good Times Restaurants Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
875f2456-0b63-497f-a38a-73394bc7d278	Great American Bancorp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a32e9f29-f109-4417-b5c2-f3e019fdb2bc	Gulf Resources, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8417ab19-7268-43bb-940a-fda177927b2c	Gurunavi, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
900e6ec5-beb6-4bf8-951a-4046ac3809be	W.W. Grainger, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
43b30ec5-1582-45da-bf40-8e46b2a05d63	Halliburton Company	65d0e4a9-d017-4560-a887-bd1305b826a5
3abe7106-04fe-47d0-8b74-6eb371cd53ed	Hasbro, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c746dc2a-5cb7-4ed7-bc44-c0d7b40b8e98	Huntington Bancshares Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
c3f76c87-d5ba-4e57-b5e4-550389bb779a	Home Bancorp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7d305d99-7aff-4661-9357-deb718f6bd2e	Horizon Bancorp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
236c6819-3496-4cbc-b8fc-a77b461dcaf2	HCA Healthcare, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c9ecbf0a-1ca7-4673-87c1-ec919521d366	Huntwicke Capital Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6453c361-a435-4896-859c-14e46197ce44	The Home Depot, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a97fe92f-05dc-4f4b-9b6a-a32bb6c0577e	Hadron Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4bc1b172-8c9d-429f-9a7f-3c58c59fad18	Herald Investment Trust PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
7688b666-8606-4965-96da-747cc52f50a0	The Hartford Insurance Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e169b331-0d71-4513-91e0-80f44be717b9	Huntington Ingalls Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e15ee3df-3b07-4b8b-891f-23b7595f0353	Henderson Land Development Company Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
cb33229d-ccbe-4311-8e32-76c3e2672407	Hamilton Lane Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
5ef7b1b3-5c0b-4d63-bda6-d480d53f2a9f	Hilton Worldwide Holdings Inc. Common Stock	65d0e4a9-d017-4560-a887-bd1305b826a5
1fa325e3-24e8-4bc2-8552-a493be278b08	Honeys Holdings Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
e6ae33cc-c3fc-45e5-b57b-5eee6a11dda0	Honeywell International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
28acceea-61ed-474e-88da-d8503f672034	Honeywell Aerospace Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
df8ae690-bf70-4e16-98e2-7060877bc8c8	Robinhood Markets, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0eceb6b7-a7af-45a8-ba91-874924e9b11e	Hewlett Packard Enterprise Company	65d0e4a9-d017-4560-a887-bd1305b826a5
882edd6f-9f79-4e1f-a55c-eec5f223f346	Hamamatsu Photonics K.K.	65d0e4a9-d017-4560-a887-bd1305b826a5
d83b4599-d42d-43ff-8afb-8cfc65fb48bb	HP Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bb81a6e3-3a83-4c5f-b7cc-9390d9945f2b	Hormel Foods Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
04af1e39-5f57-4f99-a784-a6694218fa50	Homeland Safety International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
daae6cb2-f3d2-4e0a-abbd-887c545cb472	Hoshizaki Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e41e0768-ef36-42d7-8724-f48eef8571fe	Henry Schein, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1375eda3-5463-4c16-b9d6-76aaabd6c009	Host Hotels & Resorts, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1f94840b-ac27-4d7a-8ab0-c5511d08893e	Hestia Insight Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d9fb7c62-1957-4445-8e2c-6fbbd74ee2f9	The Hershey Company	65d0e4a9-d017-4560-a887-bd1305b826a5
779a654a-fd32-4d02-bdb5-25fb7a900790	High Templar Tech Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
1c5d3d32-bddb-4bd8-baeb-a18b0ded873a	Hubbell Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
301027fa-496f-4d76-9e24-947f73a2554e	Humana Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
872264fa-47e8-4812-9ce7-f5807cd6d8f4	Hutchison Port Holdings Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
6675c63c-b8ff-404f-a875-6d485f775e22	Heiwa Real Estate Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
158a6586-ecb8-4c2e-bb6a-2878588ad4cf	Howmet Aerospace Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e5f909ed-eb6e-491e-9dec-574694727a78	Harris Exploration, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a5fd68c7-80e8-42bc-aff2-34376caa8b70	Haymaker Acquisition Corp V	65d0e4a9-d017-4560-a887-bd1305b826a5
d4255628-146f-4df1-a81f-f826a6679f9d	Innovative Aerosystems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4e62f124-5409-4b7c-976d-8eeb87511908	Insurance Australia Group Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
8025177f-3a77-4e8d-8c60-b914447d374a	IB	65d0e4a9-d017-4560-a887-bd1305b826a5
ffd80a56-e4f4-49de-88d4-d278b679588b	Interactive Brokers Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aa464059-0b2d-4b4b-a564-9bcdb4d6a5f1	International Business Machines Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6c86fd7e-41a4-4075-bd49-91aa8c50a036	Integrated Business Systems & Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e28cb159-ef24-48e0-883d-9de61f1c4c89	CTF Media & Entertainment Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
0c7610ef-7b20-47ee-bf17-a9e20855ced5	Intercontinental Exchange, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1067809a-8c7a-4b96-9de2-0e1d049f477a	Intchains Group Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
308b8bbe-b06d-47c9-867a-e41ab1eb2097	InterDigital, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e5329ad6-35ec-4205-ae6a-4406f70afd53	IDP Education Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
bbd59dfb-5cd8-474b-8600-4c648b7ed206	IDEXX Laboratories, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
528344ec-c070-4511-894b-d2bf7c56e101	Ivanhoe Electric Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7cab967b-75fe-41d6-b7e9-69961c766545	IDEX Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
260a5f6d-e865-46b0-abf0-0ffb6baa33cf	International Flavors & Fragrances Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8dadb12c-0975-4ce4-b634-2b0fe986b74a	Infrax Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
450ad3d7-57f6-46af-8d41-96a2bff14139	Igene Biotechnology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3c61a4e-a77b-4a50-86b5-0d80a797f796	IHS Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
3f405325-7d06-496e-92d0-6ba9bd0bee87	Webuild S.p.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3404513-45db-4cca-b442-d4dd9a248cc0	Incyte Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
fd473249-4865-4773-bac2-c7440070da4c	Infosys Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
41d7ff6f-c241-4de0-8951-bc12d8e5e67a	Intapp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
20e9971a-a8d7-4c17-b068-586d0cd21bc6	Intel Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
42db47b2-8136-41e3-9386-da8cdb18f97b	Intuit Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
93103e61-903f-4e48-9d07-8a7c1945b331	Invitation Homes Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f0fe3c13-c47a-4af7-bc00-06179388b0e8	IonQ, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
71777f5a-ab9e-4ee1-a4fe-cec44a7a36fd	International Paper Company	65d0e4a9-d017-4560-a887-bd1305b826a5
52bd6fd0-4e39-4fed-9f34-41ed7535387d	Interpump Group S.p.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
7aa5163b-676a-42be-9c45-a2e30e59860e	IQVIA Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9bf71f18-63a9-4202-9da4-616978051866	Ingersoll Rand Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
99982179-cb63-4bfc-9814-7dcf94dc185d	iShares Public Limited Company - iShares MSCI EM UCITS ETF USD (Dist)	65d0e4a9-d017-4560-a887-bd1305b826a5
a1226419-dadf-4744-adcf-445533ef1451	Iron Mountain Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
e9eabecf-cb20-4910-b35d-8f39dcb8de74	iShares IV Public Limited Company - iShares Fallen Angels High Yield Corporate Bond UCITS ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
abcf9ea5-7b8c-4ee2-976c-dc1227ca9201	iShares Canadian Government Bond Index ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
357b6c1f-e0fb-4878-8598-d15ee7f4aa34	Snow Rothschild Acquisition Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
7d4133ff-c4fd-4794-b28c-beb337ccd69c	Intuitive Surgical, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4b77e064-412a-4941-bcc5-d24800fc8cd4	ReGen III Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
0abcfd4c-481d-4934-862a-3e22e3abb1f1	Gartner, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
31efc281-dad9-4c8e-ab53-4b2b718b1c2e	ITEX Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
2dcab269-8c29-4a52-8acd-f75538e6b043	ITHAX Acquisition Corp III	65d0e4a9-d017-4560-a887-bd1305b826a5
bcadcaee-412e-41c6-a4f3-4215e33e5ba4	iTech Minerals Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
c95be051-3c14-427a-9fd2-e8a782444ee1	Illinois Tool Works Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
870ace25-650d-49ec-ad5e-efcfbda1dcf0	Invest Acquisition Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
808b044e-7de4-485a-be84-92a22e7930c7	Invion Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
5c04f538-b357-4cdc-946c-a09b4ee20e27	Invesco Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
b6840bf3-9d66-4169-9409-7a879c544836	Jacobs Solutions Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
58db2230-d1d9-4091-8137-2f0452a39fc2	J.B. Hunt Transport Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a1f52c59-60b1-4c2e-ad3d-cd08c7aa6e5f	Corporate Backed Trust Certificates, Goldman Sachs Capital I Securities-Backed Series 2004-6 04-6 A1 3.50	65d0e4a9-d017-4560-a887-bd1305b826a5
e68abccd-f7f8-4620-b04e-7c051745ad5c	Jabil Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dd762cb8-7b4e-4a7e-a020-708021313c54	JetBlue Airways Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e80e2698-9691-4e76-984b-d6abc8110fb4	Johnson Controls International plc	65d0e4a9-d017-4560-a887-bd1305b826a5
1c68ecf2-38fd-461b-9025-a9a0cb471888	707 Cayman Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
63d98d9b-ac2a-4b28-ae61-2c3e036d85de	Jack Henry & Associates, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3dac5782-01e7-43ac-9027-5c4eb30cad75	Jack Nathan Medical Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
a9f10f3d-18da-4639-975c-d2b74a69fdca	JEPLAN Holdings Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
07755ed5-0091-454d-bdf8-9d4b3e15abce	JPMorgan Chase & Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
d971426b-3907-4b60-bc08-dab8dd629d0e	Japan Post Insurance Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
728e8d77-c1bd-4495-9d40-2a8fcb89cb4c	Juki Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b48c82e2-7407-4f52-b23b-44bc9c171b83	The Kansai Electric Power Company, Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
818b7918-5bdc-499a-b79f-55feac276544	Keurig Dr Pepper Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8a2de175-3fd5-449b-aaca-eb3ed5ae13b1	KeyCorp	65d0e4a9-d017-4560-a887-bd1305b826a5
8773a9b6-9547-4317-9a40-edbc739b925f	Keysight Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6b57240b-f3fb-49ff-b118-52a4e2c32b3c	The Kraft Heinz Company	65d0e4a9-d017-4560-a887-bd1305b826a5
439bf650-1bfe-40d0-9904-eccfe50a15c9	Kimco Realty Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
5595a1ad-6749-46d7-b25b-6da01c8af12a	KKR & Co. Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3975a74d-3f12-403c-8a0f-99a2018b2e02	KLA Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e8d98713-4295-4316-b0a9-d90d4c1158ff	Kimberly-Clark Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
93968a73-d2f1-4e6d-ab14-966c10523172	Kinder Morgan, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
37662d5e-81da-46f8-9969-5f49fb6bb12f	The Coca-Cola Company	65d0e4a9-d017-4560-a887-bd1305b826a5
4d2b4a4d-44d6-4738-a7f0-979642101401	Kolorfusion International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e77ae51d-c94d-4ebf-8cc8-f260a97f1fd8	K+S Aktiengesellschaft	65d0e4a9-d017-4560-a887-bd1305b826a5
f73fef0d-9839-451c-8d3a-9d32de2c2a14	The Kroger Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
f0f3d1bf-1bb7-487d-92a1-16bdbedfd447	Kenvue Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
44eeba93-c1ef-4dd1-8bed-2af6496e5681	Loews Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
92230392-2dae-4a06-a128-c77b5a150b05	Leidos Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
887fa841-66ea-4396-a11e-c8a787618417	Lennar Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
aba32e1b-827f-4306-a53a-b6b93e15d992	Leapfrog Acquisition Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
5ea953cd-4561-4d3c-ad0e-54766fa121c3	Lion Group Holding Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
cb17ce1d-32e0-40bb-b795-327df01905d1	LogProstyle Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
86e86cc1-9ae5-4d25-8368-ee093ecaccfc	Labcorp Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7aefd6f9-3c9e-4bda-8cff-a13ea1136eff	L3Harris Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dced6b26-0865-4ee5-91f3-b282ec611173	Lennox International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bc514b26-2479-4b94-b8dd-2beeba9a4c9a	Linde plc	65d0e4a9-d017-4560-a887-bd1305b826a5
5b08e2c5-8c05-4479-adba-63f30cf2f61a	Liontown Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
4e16c5e2-6e7c-49fc-96e4-2c6e8629a074	Lumentum Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ccc5dd8b-2a44-4b5d-8fd9-5e3fcfa9eb5d	Lake Resources NL	65d0e4a9-d017-4560-a887-bd1305b826a5
8c671989-554b-4cf4-809e-f99ce72a3676	Eli Lilly and Company	65d0e4a9-d017-4560-a887-bd1305b826a5
267bf01b-60a5-41d1-a3dc-a7004d51d083	Lockheed Martin Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8ac0811d-6f3e-4865-bf54-14379935612d	Linike Medical Group Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
6d72db92-8c9b-4038-a4c5-e2136f902246	Alliant Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
78e6274a-a9d7-4ff0-8da4-712f76f1aff7	Lobe Sciences Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
b4a2f11d-9aec-4e43-a631-3fad7b56f816	Black Spruce Exploration Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b6042754-405b-44b8-a0e3-3607f00a0d10	LeonaBio, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4d3a1341-f785-402c-ac54-d49fad8b8f73	Lowe's Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f6da2349-50fa-4705-86b9-e2f0e2551b97	Lam Research Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3ed5f3cb-4a06-4659-9ee0-e7c7b4b11a0b	lululemon athletica inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
202d46f4-12ec-47b8-bd1a-85c96fd61bcc	Southwest Airlines Co.	65d0e4a9-d017-4560-a887-bd1305b826a5
8c597efb-870d-4613-bf7b-7e39510cd055	Las Vegas Sands Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
c83ce0d5-f4c0-4b05-8842-6e446e155550	LyondellBasell Industries N.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
031d58d2-9f91-4c12-981c-8bde930bf7c5	Lycia Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2b88784c-658b-4ed0-9f14-9a59604c229d	LSI Industries Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
eb41a7b5-800c-44a2-bb75-2f2790a4e5cb	Live Nation Entertainment, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7e8ce713-a3d8-4800-a6c8-ff922f85ae4e	Macy's, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ace4746c-c8a8-4da8-9ac7-51c240043723	Mastercard Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
fb080fc5-2288-4d50-b414-84d2f9e63602	Mid-America Apartment Communities, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
85c463bd-256d-4fbf-8d74-9ad6de2e7970	Marriott International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6a71d956-d1fb-452c-93da-bccf4d131f9c	Masco Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c45ded95-f9ce-42d7-afcb-dcf4ff065b3e	Mabuchi Motor Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
997bc975-67e9-41ba-b355-814836c23878	McDonald's Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
9ab4400a-00ed-4830-94f5-1ffa1335537c	Microchip Technology Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
919b3f14-1262-42cd-b5e2-14150a04155d	MGM China Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
2830fb7a-649c-496f-ab0a-7d73d4a881b8	McKesson Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
4dd14d3d-ad35-4898-862e-86e8a01097b8	XAI Madison Equity Premium Income Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
5c2c3b29-3bfd-4715-9f4f-b64fdf892535	Moody's Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
9b3e84ac-1ce1-4cb8-893e-6d8da741f3c7	Media Way Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
ba5a6f65-31b4-45f2-8563-eda912e5edab	Mondelez International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3996e55e-9e85-4bda-958f-8bdfae9d08c6	Medra Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ceeefed2-9cdf-4056-a1a0-bd7cd6675b14	Minsud Resources Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
f1520808-3de0-4d39-bf57-dfe734498e24	Medtronic plc	65d0e4a9-d017-4560-a887-bd1305b826a5
be9d3365-430a-44a2-ac3e-54b89178d775	Mayville Engineering Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ea576d71-de1c-47c4-bef1-20e4d9e083f6	MercadoLibre, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
430e46b1-0076-424c-a6b9-c4a355cff927	MetLife, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d00cfae6-3c67-4d50-8bbd-1bc17abff345	Meta Platforms, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a5c567d0-fa01-4784-9a5c-a198e3f4ea84	Aberdeen Municipal Income Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
d6ddf868-64a2-4363-89c3-db74197dbe34	Magna International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e085fa37-fe2f-4aed-ad61-4701cdc44657	MGM Resorts International	65d0e4a9-d017-4560-a887-bd1305b826a5
0d8f8a2d-fc4b-4341-989b-c36b01b350c1	Mitie Group plc	65d0e4a9-d017-4560-a887-bd1305b826a5
06c514fc-295b-4a2f-a3eb-12b2eaf28efb	McCormick & Company, Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
36bcad2a-4e89-47ab-b1f3-52a7e0a96070	Marksmen Energy Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4653136c-bb6a-41ae-918c-cfcfdcd2649c	Martin Marietta Materials, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a52ec509-6cb1-42ab-9bb9-77762cd69802	Multi-Metal Development Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
93c2901c-7a81-4e82-b15b-bc8879645e55	3M Company	65d0e4a9-d017-4560-a887-bd1305b826a5
370b0856-2bca-49b9-a2fc-bfa202cd9b2b	Macarthur Minerals Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
ec3573d4-83d0-4b59-8d34-c6004c35b5a2	MSA Safety Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
8ffde561-8a42-41ca-96ca-50022fd4335a	Mineros S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
04c37118-9bbe-4a8f-9366-a153010c51ba	Monster Beverage Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
bfbf5a3a-2c53-4189-8705-07684e7bff91	Altria Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c350aafc-e6fe-43d7-87e6-b5e870886d27	Mogotes Metals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
518c86ed-f233-4832-a5a6-d2b6651d733a	Motor Oil (Hellas) Corinth Refineries S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
779731bd-4896-42f6-8d39-156f7583e53f	The Mosaic Company	65d0e4a9-d017-4560-a887-bd1305b826a5
0a7d143c-2560-4fe9-ad6b-95a0a47918c2	Motorcar Parts of America, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c7276dcc-6cba-495f-be03-1a9c1ee01e78	Marathon Petroleum Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
9973f3c6-1eae-4a15-acbd-592f4e16d0a4	M.P. Evans Group PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
63cde1a0-1000-438f-b962-a7da8d766b82	Monolithic Power Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd4ed020-bb29-40a5-b9f2-1202d62c65de	Mercator Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
66d299f9-9c8f-49a5-9367-bd35a8fc4a47	Merck & Co., Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4e4d6e2c-61f0-46ad-a795-878f838464ca	Marker Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
278e23c8-d2d4-428d-98ac-95f13be7e358	Moderna, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dc04a3d3-ae63-4573-a9fa-60b07171cac2	Millrose Properties, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2a5f8077-ca32-48b2-b105-ce84c75ea239	Marsh & McLennan Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bcb2f10e-e56e-423b-9b54-92445a923821	Marti Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c7bacc98-4846-4a97-9918-48658a366f91	Marvell Technology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
74dd903c-6aff-4ea0-8755-57c38963f842	MSCI Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
59d29a90-d192-431f-afde-3afe8169eefc	Microsoft Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f744291b-81c0-42cf-a2a4-21d06bfc9290	Motorola Solutions, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b8739c84-e16d-490d-bcb4-81f35fb36e70	Montana Aerospace AG	65d0e4a9-d017-4560-a887-bd1305b826a5
1a96070a-a54f-4acc-bd38-335191e3a7c7	M&T Bank Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
103a3fdc-cca9-4405-9769-e107abd82179	Mettler-Toledo International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
19a9f4b8-2cdd-4959-b091-676131dc19bb	M3, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7485b708-c702-45a6-ab2c-dee3540464f1	Micron Technology, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2b4d7d61-c427-4bdc-864e-037e8d04bc33	Meyer Burger Technology AG	65d0e4a9-d017-4560-a887-bd1305b826a5
8b0b8228-0ef4-490e-b9d1-a3fdf3b290b4	Northern Dynasty Minerals Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
f4fb288a-ee00-4662-8acf-117b72e2110c	NAPC Defense, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1b78b104-c7a5-4922-933e-3a487953e87d	National Bank of Canada	65d0e4a9-d017-4560-a887-bd1305b826a5
e0a99714-6ce2-4595-903e-56e7a993d031	NACCO Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9fa5196b-abe6-4038-8a12-77d86e574e60	Neo-Concept International Group Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
486071c1-9f8f-4521-974b-5b4116427f31	Norwegian Cruise Line Holdings Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
cff5e183-a8c2-4ce4-8c1a-8a590c669709	Netcapital Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
db3db0d5-6628-4929-888c-c5df266ceaff	Nasdaq, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
317fe3ef-7ea6-4384-828c-e166d43c3030	Nordson Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
4ade9dbc-fec8-4f56-afc4-4d627c801b37	NextEra Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
88301c74-99de-4d9d-8239-419f97e16341	Newmont Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
82497e13-0a1e-4d57-bb2f-0919874fa3fd	New Fortress Energy Inc. Series A Mandatorily Convertible Preferred Stock	65d0e4a9-d017-4560-a887-bd1305b826a5
3fc9e62b-a292-4f5e-a4fb-773630eb58d4	Netflix, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cd933205-8c3b-44c5-a143-e6a19377ae29	The NFT Marketplace, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
479a5c2b-5a03-49b0-b704-9ada96fdc62f	New Generation Consumer Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
19de08de-9288-407f-9500-20b1e193ce97	National Grid plc	65d0e4a9-d017-4560-a887-bd1305b826a5
75941f06-79b2-4e73-9929-3adc73a029bd	Niterra Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
92aebeae-c00e-4fef-9f89-e6ff4839cc9e	NiSource Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4dddeac0-a96e-4719-b4c0-aeef2150113c	NIV	65d0e4a9-d017-4560-a887-bd1305b826a5
47d33bab-8ebc-4485-9c5b-d4e945b3abee	NIKE, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7c71ce8e-fd3d-437a-aa0c-3a46f0991a95	Nortec Minerals Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
85dcb7f3-dd14-4752-8b15-436f55d9ccee	Namibia Critical Metals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
921c0fea-8666-4ccc-a718-cd5e3d3c7b57	Newmark Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e8fa0cb3-9ddc-4025-a84b-28a13fb54dac	Nine Entertainment Co. Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
8a010b92-a9f0-434a-8cdf-5ea899dc3e6a	Northrop Grumman Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
db65ed4c-440a-48e9-8a06-f967adc02ba2	ServiceNow, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4a91858e-9c3d-4cac-bac5-0e616ddcbc02	Northpointe Bancshares, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3e6847bb-2eec-4fcc-bb04-37f1f34ed80b	NRG Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5fb3077e-f4ac-4cf2-b742-8a41cc0aeb8e	Nissan Motor Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
d5c387c4-c2f5-4ff3-8e99-c3ec2daa472d	Norfolk Southern Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
26afffdd-58c0-4fdf-b2d0-77fccb92319f	NewStream Energy Technologies Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
12f0c831-a7a3-4109-9311-799415ba8ce0	National Storm Management, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
395db74e-a938-480b-9328-1c743b619f0e	NetApp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5292914a-f7c0-405a-a4a2-1b6a9d48b501	Northern Trust Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ec331c9d-8d08-4986-8251-0ce15d3be174	Nucor Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
af4fd4e8-53bf-4cb4-844b-5eb9b9f19347	Nuvation Bio Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c8e79fb4-6139-40ad-806a-88af3c014f7d	NV	65d0e4a9-d017-4560-a887-bd1305b826a5
47928972-73a9-4949-b906-ef55c07abe9e	NVIDIA Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f33c19a4-74ed-4b8a-a209-f5ee7d12b20f	Novo Integrated Sciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a8acd9a4-bf24-4fb4-a20e-bf776a41eb41	Nevaro Capital Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
bb1d1e77-5c85-4af4-a72f-6a3af50cd100	NVR, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
735af766-2914-4968-99bb-bb168dc93ee4	News Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c29f454d-35ac-4668-8eb5-ad2aa148365b	Next 15 Group plc	65d0e4a9-d017-4560-a887-bd1305b826a5
0f1be77c-3a38-4b96-89b8-062a1706e487	Nuveen Select Tax-Free Income Portfolio	65d0e4a9-d017-4560-a887-bd1305b826a5
47c36f26-604a-4a0d-bc1e-02c3ada3e9af	NXP Semiconductors N.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
33b98fc8-529d-4df6-80c8-dd07ef9acd1a	Realty Income Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b065b946-47c6-4562-94a5-43ba48b0efcc	Old Dominion Freight Line, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a1e61afe-3f60-4e99-a92d-26e2f6f3e683	OHM	65d0e4a9-d017-4560-a887-bd1305b826a5
f7064a4f-0034-488e-b0a4-3f687fbdebd6	ONEOK, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
259044bd-6573-417d-81f7-4b2364fdfba2	Olin Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3af81054-4457-435b-ab0d-4de3a8d970fd	Outset Medical, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e7211517-3be0-4b05-bae2-d3c936faaf1e	Omnicom Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1979d983-4dc4-42dc-a473-590591c7b177	Ohmyhome Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
3c39f0e8-1245-40b0-bdcd-1d5e1d5e3131	Ohmyswift Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
f01214b1-ac92-43f7-b4cb-026f7bd36a8f	ON Semiconductor Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3a3976ea-a631-4685-9f4c-65214aaee88b	Oracle Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
8a7d96b2-e828-4cfb-85e3-805d8d8204e3	O'Reilly Automotive, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd4322fe-3a24-4f0a-a061-7e785c0476ac	OneSpaWorld Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
0e396e6c-9003-4126-9038-7b24c6fdd8ac	Otis Worldwide Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c85500d6-e1cc-4231-b6a6-cd623b358c31	Occidental Petroleum Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b82d46c3-21cc-4bfe-90dc-96bfd27ba22e	Everpure, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
52844219-d456-4b59-b2cf-b4045d61bddd	Proficient Auto Logistics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
97e388f0-e3b5-42bd-9cf6-a22af4a43a8f	Paloma Acquisition Corp I	65d0e4a9-d017-4560-a887-bd1305b826a5
aad13e36-f80d-41a4-b4a9-0cea40401554	Palo Alto Networks, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2d1d0fa8-0187-4dc3-bb05-2c39267c0bb1	PAR Technology Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c41471b8-3337-44bb-9438-8d0541dd1388	Par Pacific Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f0c6e32b-48ec-4679-aeae-b19e4b04add8	Paychex, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a1900b0e-f92c-407f-9797-7ccbab8e0051	Pitney Bowes Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4ec2a23e-7caa-42bb-8c07-296d42f526c7	PACCAR Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
5736e105-7f1c-4ba5-b2cf-fa987a23b57a	PG&E Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
9cb5bcf1-6699-4fb4-ab57-92d1f211a3df	Protocall Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9def66bf-7353-4931-99e0-10741d638cc2	PCA Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
16bfa097-9ddc-4b54-b5d7-77c97652ad60	Processa Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2724ef12-052e-40d8-addb-5bdcc5f7c615	Pure Capital Solutions Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b3fea898-2099-4aba-98fd-a93ac70e2709	Vaxcyte, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
14e62cab-e721-4f44-8803-c14906ef8fd9	Precision Drilling Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d02ada49-3c71-4b73-bdaf-e7cc0825d1c4	Public Service Enterprise Group Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
84b2fe2b-cce3-409a-854a-8d85db66f1e0	Pennon Group Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
11dafdd2-0d55-4644-81bc-3acc6ae9a63e	Pelican AI Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
6ec8bcb8-44a4-481b-9116-6313311fc5d2	PENN Entertainment, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
73e5ab91-5a4a-45d2-b8db-cd1c86ebdc94	PepsiCo, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e1db5c6a-9e43-4f5a-9c98-95603fa61ef7	Pfizer Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d9799c91-98b3-4229-9260-a0ed2f513b32	Principal Financial Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3f47077a-9181-4f82-be18-693e04d509ef	The Procter & Gamble Company	65d0e4a9-d017-4560-a887-bd1305b826a5
586f9197-86ea-4fd5-8295-58c34432ff80	The Progressive Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
563ee745-a58a-437d-85f8-aa615381d053	Parker-Hannifin Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
fceebc0c-c3de-452c-b593-f52f61195d54	PulteGroup, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d77e1b73-5bc2-453c-b278-50b1a4cb3912	Phenom Resources Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
8e4fa5b9-78c3-495a-a50e-feed487be527	PT Indofood Sukses Makmur Tbk	65d0e4a9-d017-4560-a887-bd1305b826a5
be98e63f-a1d5-4445-bc87-560032abae88	PT Indocement Tunggal Prakarsa Tbk	65d0e4a9-d017-4560-a887-bd1305b826a5
12b93f91-e4b8-47c7-ba88-a4640fb994d4	Packaging Corporation of America	65d0e4a9-d017-4560-a887-bd1305b826a5
95189c0c-58b7-4ec9-aa29-e005dd80bb3e	PT Krakatau Steel (Persero) Tbk	65d0e4a9-d017-4560-a887-bd1305b826a5
27a99f6d-8017-40dd-8886-08a867b8ce53	Planet Labs PBC	65d0e4a9-d017-4560-a887-bd1305b826a5
75e45444-0f11-4035-83b0-47c4ffd092d2	Polibeli Group Ltd	65d0e4a9-d017-4560-a887-bd1305b826a5
2ad9c12f-9b96-4e43-a916-8c38daffcc5f	Prologis, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
88d13ca5-f7ae-4031-9f05-0f376fc30d78	Orpheum Property, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
83343160-16ff-40ae-9ad5-56fb5de3422a	Edge Copper Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
96d7a2dd-103c-4f5b-9530-160f9bb05a69	Planet Fitness, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1c74cfd8-c1ac-4884-92fa-0a3debc51877	Palantir Technologies Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9212d4c6-1956-41d9-8259-24bb0904d0a9	Philip Morris International Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e12f01b6-d0bf-433d-802c-488f5cb619d8	PT. Mitra Adiperkasa Tbk	65d0e4a9-d017-4560-a887-bd1305b826a5
76640fdc-7e98-4691-a9fa-9e3e2488759d	Pembina Pipeline Corporation CUM PFD SER A 21	65d0e4a9-d017-4560-a887-bd1305b826a5
4ed25327-465c-4c25-a971-e3d8e6cbdbe1	The PNC Financial Services Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d4d90381-7da2-4b8a-9e65-f2d02f40cdc1	Public Service Company of New Mexico PFD 4.58%	65d0e4a9-d017-4560-a887-bd1305b826a5
f79919d7-af42-4449-a325-aeec3eb276ed	Pentair plc	65d0e4a9-d017-4560-a887-bd1305b826a5
f428f985-f14b-4e4d-9416-39aa7fa6ce7c	Pinnacle West Capital Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
70ec9e4f-0b3b-4871-9c28-635c894f516d	PO	65d0e4a9-d017-4560-a887-bd1305b826a5
f58539d1-6451-4b0b-ab70-a59aed3e29af	Phaos Technology Holdings (Caym	65d0e4a9-d017-4560-a887-bd1305b826a5
b89fe651-23b8-4ac5-9266-cb68e62a22b7	Insulet Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
517ad513-a9fb-45fc-a483-27df73984ff9	POO	65d0e4a9-d017-4560-a887-bd1305b826a5
98aa438f-e98c-4b64-ae70-3405edfe27a3	POSaBIT Systems Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
0b896921-953a-45e3-991e-d9bf7e502063	Positron Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
21a50f3e-a916-488a-905a-514b3704c1b6	PPG Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4500d079-6641-4307-b8de-612c738e8588	PPL Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6875e3ff-99be-48f2-9324-444ad4ddc367	Prosus N.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
f4910f45-280c-4f09-aa37-710a76923de7	Prudential Financial, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
39f56ed5-fab7-4323-9c01-988ee5a2de55	Public Storage	65d0e4a9-d017-4560-a887-bd1305b826a5
518b33f3-826d-48f8-b4fc-d70e6823c498	Paramount Skydance Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
dbacf78e-18eb-4023-8aa0-2ec86c044414	Phillips 66	65d0e4a9-d017-4560-a887-bd1305b826a5
982edfef-c87a-4d90-8f6d-bab501d97d15	Patriot Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
d486f324-d462-4b70-ac15-3721799f0ba9	PTC Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8c626b29-eb60-4d7f-9e37-7aa5f603a06b	Prudential plc	65d0e4a9-d017-4560-a887-bd1305b826a5
bbc3f27e-b457-47f0-8eeb-f69186b4ff2e	Quanta Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9f70c397-64b9-4435-bf8e-2a344fa6611e	PayPal Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
06ab6846-c1a3-439c-9632-c8b044b912f5	Qnity Electronics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cb78a3e4-5678-452f-bef2-168f0725a099	D-Wave Quantum Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a2cec92b-a1d0-4379-b777-d1ee0ecb0721	QUALCOMM Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
ce330384-7f2d-4c58-81d5-7b1cc999391b	Qiagen N.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
6a2312bc-1854-4ac9-afe1-9ac08cc627d3	QENEX Communications, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f983489f-edf9-48a5-be1a-76ab9c50eda2	Quest Water Global, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
81f49e9b-43aa-4e9e-97f6-600a404eb8aa	Quantum X Labs Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e8cc756a-4ec7-4725-bb49-70ec411287ce	Radial Research Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
50ac0fb4-02fa-48a7-84d8-024acbeae1b2	RBC Life Sciences, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
edf7318b-2b19-40bf-98a8-197958612257	Royal Caribbean Cruises Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
7e16f83c-b2d5-457f-9e53-1ffbc3ad52ef	RSE Archive, LLC	65d0e4a9-d017-4560-a887-bd1305b826a5
195c51f8-734e-4e0e-9316-b4faa0de3381	Reddit, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7fff5307-4ca7-496e-9335-891b80778d6d	RDT	65d0e4a9-d017-4560-a887-bd1305b826a5
7e62cc22-f93c-4f35-bb77-efc9a24a4fb2	Reborn Coffee, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
536215f5-2ec5-41f0-bdbe-b432907afaed	RareX Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
aaa8a884-4dd0-4f44-8f09-d27c27df7542	Regency Centers Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c2fc7711-c4fe-474f-bbf2-546d5d2ea6e8	Regeneron Pharmaceuticals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
622d33f0-5138-4c0a-8168-5c5e8c9722ef	Regions Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f1b44c03-27a0-4746-a7a1-8ee8e5b9f987	RF Acquisition Corp III	65d0e4a9-d017-4560-a887-bd1305b826a5
deab507a-d9ab-4fe8-bb62-b4cfd7202fad	Regional S.A.B. de C.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
884396f1-8108-40f5-bf3e-11e25001926f	Sturm, Ruger & Company, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d4e17f8e-9cc1-4990-8b35-d171406940a0	RIT Capital Partners Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
bffb5091-9b1d-4a42-a951-64d24328fead	Rivex Technology Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
47eb536c-a7dc-4492-90d4-9b4964583612	Raymond James Financial, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4c1ebfd8-13d1-405e-aab8-2e259b9444fc	Rocket One Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c778e6b5-23da-41ad-9c9f-9591db493b07	Ralph Lauren Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
a20109d9-1022-4cfe-91a9-0440b7d2ef66	ResMed Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
62f01682-9513-4303-bf0b-b4ab873ee208	Rightmove plc	65d0e4a9-d017-4560-a887-bd1305b826a5
108f8c45-a5ef-4070-be44-303dfe34d596	Ramsay Health Care Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
b77ee450-7687-4740-95c0-2df5a3402d3c	Reno Gold Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b6149f65-5588-43a1-b993-56ca0d45269b	Royal Olympic Cruise Lines, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cd541171-28d9-45ad-8355-cffe622bb80c	Rockwell Automation, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
46a722b6-b1a2-4422-9cff-fcd8a2924d78	Rollins, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
34a2b646-7c6f-46e2-8ee7-274f121fe2df	Roper Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
87c96a26-82af-43a0-92c9-8b91328aab06	Ross Stores, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
dfbcc7f0-9f42-4d06-a318-bb9c214f3bf8	Regent Pacific Group Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
0b7cbe80-931b-42b9-a205-edced1c9e6dd	Cohen & Steers Quality Income Realty Fund, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0478002a-175d-462d-a24d-df1f7412f439	Reflect Scientific, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
81ead671-e173-4962-85dd-7f35555e936b	Republic Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
947707ad-cba4-45fd-aa99-87ab8dc49c1b	RTX Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1ea73937-97ac-4833-a235-c291906eeb88	Revvity, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
db2c519c-89aa-45b1-a47c-9bbb682661ab	RYTHM, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
69cc0634-a022-4197-88c0-434ba4912763	RYU Apparel Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7664724d-c34d-47b7-9f48-3819b8e931f6	SentinelOne, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cdf93cdf-37ad-468b-9cb3-f24929af59f3	Straumann Holding AG	65d0e4a9-d017-4560-a887-bd1305b826a5
6fbd1aca-e9c2-472d-8047-8bf0d0e0ea04	SBA Communications Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
270a2350-397a-49b4-8e1d-1c3609d5e49b	Sibanye Stillwater Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
69f29e41-950e-478a-8f35-c3ce4cb37e82	Starbucks Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3a21a2e8-55a6-48ea-ade0-dc65d0939aba	The Charles Schwab Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
523f7b8f-1211-4054-8434-fde246a48b8f	SPACCircle Acquisition Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
fc810250-9b53-477f-bb30-ef5948a0c356	Sdiptech AB (publ)	65d0e4a9-d017-4560-a887-bd1305b826a5
e1314c42-48bb-4f4a-95a8-d66ba3c24e76	Seelos Therapeutics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
707ebf7e-eb22-463f-999c-2c5f9b0ca2ad	Stora Enso Oyj	65d0e4a9-d017-4560-a887-bd1305b826a5
e9fb64dc-3ca4-474d-a4a9-13a7976df4d4	SeSa S.p.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
f34c71da-17c2-4924-90c1-a9a68e1bb08f	Success Holding Group Corp. USA	65d0e4a9-d017-4560-a887-bd1305b826a5
aec0f772-4b5e-4519-a0d9-e318ae2adfce	Schindler Holding AG	65d0e4a9-d017-4560-a887-bd1305b826a5
0d9867bf-bd01-46b0-9dc1-2067429e2eb0	Shopify Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d2ea43d8-75e9-4db7-bbec-79f9e6b7267c	The Sherwin-Williams Company	65d0e4a9-d017-4560-a887-bd1305b826a5
ef69653d-9f35-4ea6-a646-a7604dacf958	Resonac Holdings Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
23cb4480-3a33-4acc-9c2d-e2262a4c841b	Sinda Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
ca61d96f-de3c-4354-ba26-8b90fd63620e	SIR Royalty Income Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
c289a7e3-cc07-468a-a4a1-ff8620fd5c81	The J. M. Smucker Company	65d0e4a9-d017-4560-a887-bd1305b826a5
e8645de0-a130-4eaf-93e9-9e3ae2f0c259	Shikun & Binui Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
74d27a7a-0773-4317-aab0-1a8e0590a430	Skellerup Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
c1085cd3-7781-4786-8b47-330f45c998cf	SK Telecom Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
393c332f-ded5-40d9-bb22-0d866547c542	SLB N.V.	65d0e4a9-d017-4560-a887-bd1305b826a5
900ddf4b-ef99-4e48-9d61-05694717a628	Stella International Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
8b0a7402-9239-44cf-b536-62f630a71e29	Super Micro Computer, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
93d0d7b7-9006-4ff5-a884-240a2539ad4f	Sierra Madre Gold and Silver Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
595e205b-d3ef-4778-98b5-a483cc5d89da	SMA Solar Technology AG	65d0e4a9-d017-4560-a887-bd1305b826a5
f81161b9-aadd-493f-9605-34da2a9f6c20	Snap-on Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
7f8fff54-8668-4724-bf8a-ff8f8049f1f8	Stryve Foods, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b86da64c-be9b-46ac-9e51-8ec9874f7836	Sandisk Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1854fc33-9f8d-4ff6-bc80-3dbe7dfcfafd	Snowflake Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c665289a-2dc3-4654-a475-386c6769809c	Synopsys, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd7d35b6-8822-47c2-bb2a-1f375f6e1305	Sun Pacific Holding Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
e87a277a-6a1f-4b6a-a2c7-d86c10b5db27	The Southern Company	65d0e4a9-d017-4560-a887-bd1305b826a5
b38d8786-9528-4a3e-b0fb-d16797de06a5	SoFi Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2003dc2c-8c53-4484-aee3-2c84be6933a0	SOL	65d0e4a9-d017-4560-a887-bd1305b826a5
47f023d0-5858-4122-ba76-3d82a458391c	Solventum Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d7357d17-7721-4e16-a590-b591965c10d4	Southern Michigan Bancorp, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2571c98c-33ca-4a9b-9fbf-8a5400e5ac6f	Spark Energy Minerals Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8b850232-83ae-43f5-89ec-76c44237a6b7	Space Exploration Technologies Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
bf5ac5f4-8d55-4a3c-8524-b1ed65f71e31	Simon Property Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
65c60d57-8b8d-40b4-8c72-6b5ddc5ccd0c	S&P Global Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7a4c8be9-1279-4723-bae5-9de11f336836	Starpharma Pooled Development	65d0e4a9-d017-4560-a887-bd1305b826a5
ba546120-22b7-4d9d-a193-1b311c67bcd3	Spotify Technology S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
012ec8b2-5efe-4a60-991e-2c71ebe18b6a	Scorpio Gold Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
75000aac-4516-4878-9613-934c3bde1278	Sempra	65d0e4a9-d017-4560-a887-bd1305b826a5
9e0a1872-446a-4782-bc3c-a20f47f47eca	Spirits Time International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
db2d9a62-e0df-4764-9470-e130ecfed483	NXG Cushing Midstream Energy Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
e44e3b44-ae28-46dd-9e67-e3b107fc532b	Suntory Beverage & Food Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
90e37724-0a10-46c0-ae85-46c922e9f5c9	Stewart Information Services Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
7aa04580-986c-4131-8a9f-af28527c6193	STERIS plc	65d0e4a9-d017-4560-a887-bd1305b826a5
2e35ac3c-cb50-418b-92f8-555f18de2f51	Strike Group Co., Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
bcda1c81-dece-4b4f-a996-a3ea5210a012	Steel Dynamics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a7e3c1b1-c1da-4919-bd7f-82837b3a0963	State Street Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
43046953-8cf3-4082-8d1e-79fbf87a8e83	Seagate Technology Holdings plc	65d0e4a9-d017-4560-a887-bd1305b826a5
737988d8-0e83-4ea8-b22b-e0fc3a2a057c	Constellation Brands, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9531ba60-a3e3-4eb1-ba8b-477cc8de39ce	Substrate Artificial Inteligence, S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
5379dda9-42f0-45fd-bb72-9b519bdf3ca5	Svenska Cellulosa Aktiebolaget SCA (publ)	65d0e4a9-d017-4560-a887-bd1305b826a5
db410f2d-8a24-430c-b38e-63c3d7658167	SRIVARU Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
148d4acb-b59e-414a-947a-c1fabd67ebad	Smurfit Westrock Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
c6a87ec2-549d-47c1-b120-e73ed9aabe5e	Stanley Black & Decker, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2ae168b0-f3af-4c90-bc7c-ce9e40269005	Skyworks Solutions, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
659aa198-22c5-4ef4-9c03-5d8d1f264121	Swire Properties Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
32fbf3b7-b1bc-4049-9024-c01d772dce26	U-Swirl, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a33f4ec4-5acf-423a-9764-a97b3bc527e8	Synchrony Financial	65d0e4a9-d017-4560-a887-bd1305b826a5
f1a3f455-37d7-4e93-9784-6f15578d9b87	Stryker Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
ef4e6974-adad-4008-9b06-0133eb279071	Sysco Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
d5e8dc09-be11-4b49-96f1-d2f092bda5ec	Sizzle Acquisition Corp. II	65d0e4a9-d017-4560-a887-bd1305b826a5
4079bae8-de14-48df-a20f-ed8773d2fe7f	EUR/USD	0db01943-12bf-4fce-92b7-92139c54eae2
59a8c456-2bb7-45d3-a456-a36651271549	AT&T Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1ce01171-450e-4cfb-b481-a9dd93e10f17	Molson Coors Beverage Company	65d0e4a9-d017-4560-a887-bd1305b826a5
8208a1fe-034c-4192-a210-8ea410569534	TEB Bancorp, Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
7f1daac9-362c-44b0-8aa9-2294a17d20b6	Terra Clean Energy Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
23ee918c-62e9-4f4f-86c7-65a1174f5934	TechCom, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
65cf3b27-92b4-4e82-a85d-63e79856e87d	Tocvan Ventures Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
f4fbcd12-38d5-4da7-b580-f450ed832b6b	TransDigm Group Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
15843fbf-a837-44f5-a0af-50dcc3948a8b	Teledyne Technologies Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
081ca41d-2c30-4de0-a361-fb39057234b7	T1 Energy Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
4838fed7-fda2-48af-b9f5-1656dadffe23	Atlassian Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1c96c40e-b391-405b-bbae-877c1b7da7bf	Bio-Techne Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
1afb0045-bd50-4296-acbb-e1a3576699a3	Teck Resources Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
dfe30118-5134-4b98-8e4d-d6e98d712c84	TE Connectivity plc	65d0e4a9-d017-4560-a887-bd1305b826a5
d7511ca6-4895-4cde-bc11-c15e3681bb3e	Teradyne, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9af5f3d8-833e-41a5-ad0a-62c6d9c69b83	Terax Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
32972f19-bbea-43ad-a6b1-bdda881e3f46	Truist Financial Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
03d6e50f-28aa-4df3-a5d4-0ae8f214140f	Tecnoglass Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
92b92b2a-5902-4fa5-866e-bf03008d1c38	Trigano S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
9ca44d97-8e6f-41ff-916b-8178a4804d18	Mercanto Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d568c323-d917-4a11-9b84-d685fcdd9b31	Target Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
4abb7846-7c8d-401a-a9a7-23aaad4ad1bf	TH International Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
0e1a4dbf-8379-4a82-a143-dc80a633a08e	Thermador Groupe SA	65d0e4a9-d017-4560-a887-bd1305b826a5
9b9eb7f2-9269-4678-be40-b51fc34a21a4	The TJX Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
c4203708-fa3e-412c-a282-429a2b7cda0c	Takara Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
56668fe8-7c4d-4fa7-bfb4-4c2ddc078b3e	TKO Group Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
0d4eafd1-fe00-425e-bc96-dbcbc0eb6a46	Türkiye Vakiflar Bankasi Türk Anonim Ortakligi	65d0e4a9-d017-4560-a887-bd1305b826a5
a49c0571-cd7f-4170-9fa9-9db36c1ca98e	Telpac Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
041c8f45-fe0d-4576-aca0-e8b32472b952	Toyota Motor Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f3c112c4-b5ac-48b0-9b57-0696c7231261	Thermo Fisher Scientific Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
01e14559-5f21-46e7-959d-1609e3346392	Temenos AG	65d0e4a9-d017-4560-a887-bd1305b826a5
b1fc3fff-17d2-46e8-97d1-880d128f3625	T-Mobile US, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
59dcac31-100e-42ed-a1ca-da7b7f9b5003	Tengion, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f4aaca65-07ca-41e7-8cfb-8ec5b6c711ab	Tiny Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
898ad6c4-22b0-47c6-9d27-4896d584f6e1	Tosoh Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6b4c5151-ae52-4844-b4a0-15fba0672a11	Trio Petroleum Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
289894c6-3adb-4bb7-a9d3-5d7632b8c513	Texas Pacific Land Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
afc7b70b-fa2a-4963-8a45-8defe1a97cd2	Tapestry, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b8c2f71d-5609-4ace-a5d8-2c935608b3f8	Track Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f1cfbcad-c09c-4875-a235-b32ef873a940	Targa Resources Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
f6ebae62-8bf1-4ba5-9d2b-458a69d269c7	Truleum, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cd5a8e94-974b-4748-a0bc-c59ff0f0efae	Trimble Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d759063e-1b20-4893-9c92-0860e535f857	T. Rowe Price Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
1f12d0f0-0558-40d9-adcf-c8d0ae41ded3	The Travelers Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a66bd6b2-f273-447a-b7ea-9180eb67efc8	Tenaris S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
728a9d82-d715-445c-b96c-014963dbfcf8	Tractor Supply Company	65d0e4a9-d017-4560-a887-bd1305b826a5
4a6831c4-4709-4c4c-abdb-bd2775e26cac	Taysha Gene Therapies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aaa56f46-da3f-4fb7-bc52-45d509bd5a8e	Tesla, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
700f7583-c095-438e-9bf6-86c01b87ebb1	Taiwan Semiconductor Manufacturing Company Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
9b2e12e2-3fb6-4061-a3e8-c252872c07f4	Tyson Foods, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
da7c4534-5cd1-4c7d-95b7-309d6118d63f	TerrAscend Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
414365d2-1c36-4aa6-b0e6-da6c60d50410	TGI Solar Power Group Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f943289c-c13d-495f-aefb-4b0b9359fe05	Toyo Suisan Kaisha, Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
9ed1ef03-faac-49ca-ac0d-91330090c11f	Trane Technologies plc	65d0e4a9-d017-4560-a887-bd1305b826a5
712c0913-8ed4-4873-94d8-6a4ea99d6b93	The Trade Desk, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b62d05f7-7946-40f4-8fff-c3002abe5b73	Tokyu Fudosan Holdings Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
a70fecda-85c6-494c-add1-1aad3c91680d	TTW	65d0e4a9-d017-4560-a887-bd1305b826a5
c73aeca5-9d03-4b9f-be05-c6394c526f9a	Take-Two Interactive Software, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2a4053d4-f325-4722-a5f5-e27450e8db26	Texas Instruments Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
55f1404c-116e-4eba-9da9-6dd432f1d8fc	Textron Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
df28282e-20a5-4eef-9dd6-afe5e278d7bb	thyssenkrupp AG	65d0e4a9-d017-4560-a887-bd1305b826a5
c481c21e-f34b-498f-969b-46a7f1dd960f	Tyler Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b9154016-6540-485f-a20f-b6109a26f7a1	Tyro Payments Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
0b59b873-875a-4d3b-a6b9-5058c202da6e	ThermaFreeze Products Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6f16f02d-a41e-4801-8e61-cc89599e3afc	United Airlines Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
83c96cea-81da-40c8-84a5-9299df824116	Uber Technologies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bd9b360f-77a5-4371-af2f-bf5c91155a9f	UDR, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aeda443b-92c9-49b5-8296-dc2f761ba398	Universal Health Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
740afc60-a9af-4c2a-b24a-13f795398b44	Unilever PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
ed1cc8fb-ed85-4aac-8842-b2069d80851c	Ulta Beauty, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a7d3640d-dd96-4362-9e5d-7eda91383af4	UnderSea Recovery Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e83fdd45-b181-4041-852a-8e409f9d531a	UnitedHealth Group Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
aabdc7dd-ac3d-47bb-9685-bb8cfc20a7a1	Union Pacific Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f66a854f-b54b-4c70-8ea1-9e19b719de4e	United Parcel Service, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
fff89380-45ef-42b5-b95a-b0223afe0b19	United Rentals, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6ef16c0a-5e35-4d3e-8e64-67b5b7737c05	U.S. Bancorp	65d0e4a9-d017-4560-a887-bd1305b826a5
423cd637-5d2c-4252-9c0c-a0674dad15b8	StablecoinX Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2eeb447c-4220-4d0c-a9c5-9bd3d7358266	Linkage Global Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
29c91884-0df3-46bf-936e-a3b8ee643628	Visa Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ddbd161e-be05-427d-bf88-f6f148384b7d	Nykode Therapeutics AS	65d0e4a9-d017-4560-a887-bd1305b826a5
60833127-62ba-403b-aa99-d286a9f9a821	Invesco California Value Municipal Income Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
8b2576b1-a952-4ec5-9b64-c5b558d05044	Veeva Systems Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d0dede2f-0c65-42e1-b237-a9079dfefce4	Venture Corporation Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
119b2837-7f0e-4175-9798-eedfd52a5a53	VICI Properties Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
aa9481a8-82c9-46f2-88e1-d80a39164652	Telefônica Brasil S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
0e86e985-052f-49e8-bda5-82b7a9e17c37	Vallant Financial, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b5e9ea56-ab11-4062-b073-3558c8de499e	Valero Energy Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
7983665b-128c-452d-929f-f748e1dfeaf0	Veralto Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
40d4f1ac-d26d-4fd3-b5a7-d00cee60ba42	Vulcan Materials Company	65d0e4a9-d017-4560-a887-bd1305b826a5
e963b548-e3f6-4024-980e-453197577944	Vienna Insurance Group AG	65d0e4a9-d017-4560-a887-bd1305b826a5
79bc588a-0ebb-4989-a50b-e9dc5a907b35	Venator Materials PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
b5b14755-c7fa-434f-bf06-357c8d65097e	Vodafone Group Public Limited Company	65d0e4a9-d017-4560-a887-bd1305b826a5
b9288812-fa7e-43cc-835c-bd843f9ffdec	AB Volvo (publ)	65d0e4a9-d017-4560-a887-bd1305b826a5
e70d38dd-096d-4b4f-a68d-0290c0585a6d	Vossloh AG	65d0e4a9-d017-4560-a887-bd1305b826a5
a1472311-4cba-4072-94a5-2f6e3a263042	Verra Mobility Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
e1a40698-0bb3-4e7a-96e8-d932b0ef8920	Verisk Analytics, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
859d2fcd-6c1d-4203-91fe-1639aaf36287	VeriSign, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
61da3a50-94bc-4ea5-971b-23e455660e91	Vertiv Holdings Co	65d0e4a9-d017-4560-a887-bd1305b826a5
d547bfd1-73fb-45e3-9b24-ec9d34c34fe7	Vertex Pharmaceuticals Incorporated	65d0e4a9-d017-4560-a887-bd1305b826a5
08cb61dd-acc1-421b-9c7e-d470ba731eef	Virtual Interactive Technologies Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
cfe7d3bc-5747-4cbb-ac2c-f330c402e160	Vistra Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
9dca3420-f660-477c-8099-8031089e91ee	Videndum Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
69adbfb2-ff69-41de-9013-b576e6125f31	Ventas, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
33fd8381-8c62-4b8f-817a-7aace1a13bfb	Viatris Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
40b2e962-f2dc-40bc-bdbc-402d57874d52	Victory Metals Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
e56bd145-1df7-4788-b7c4-91924e8e3052	NCR Voyix Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
05c0d404-c15d-4742-846c-25b46c9d0809	Verizon Communications Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2c13c95e-845b-4f8c-ba48-9554227b6b51	Vaultz Capital Plc	65d0e4a9-d017-4560-a887-bd1305b826a5
9149a09e-ae66-45d6-b0c1-f6a4dc7327fa	Westinghouse Air Brake Technologies Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
6270657d-6511-48c0-a06c-88146c7f1799	Western Alliance Bancorporation	65d0e4a9-d017-4560-a887-bd1305b826a5
3b82e695-ce15-4717-a924-6ab26b95cbdb	Waters Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
120b10d1-e552-41da-aac3-b2f1137a9d94	Warner Bros. Discovery Inc	65d0e4a9-d017-4560-a887-bd1305b826a5
6b15d659-a83d-461f-9c4c-0c896b20dd94	Wild Brush Energy, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
3877c583-3b85-423e-986a-0f2488135c09	Wellness Center USA, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
35ff6d94-3ef1-44a5-81e4-ee3e71d77f5c	Workday, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5f477299-136d-49db-a569-f16bbb18a246	Western Digital Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
79fa7a57-56b2-4cb3-9e89-e8dad841d622	WEC Energy Group, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
e8bd15d7-314a-4488-8566-16e4f88e3515	Welltower Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
bcb695cc-d503-4bfc-a418-5d2ffd7c388c	Western Exploration Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
23bc3b74-5bb8-4161-b627-cf32ba26d4de	Wells Fargo & Company	65d0e4a9-d017-4560-a887-bd1305b826a5
2238d195-240b-4fd7-8659-1244f51d5fc6	Winnebago Industries, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a7c1d343-1af2-487a-abc1-ba76dfe0899e	Waste Management, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
493eae06-dc9a-484e-9e1c-cf3fc6393940	The Williams Companies, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
2eeabb7e-273e-4536-9c23-322f2a642201	Weis Markets, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
464a6bb3-e4e2-417f-9ad1-2b432cde2536	Walmart Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ffbe37c2-7d0f-404e-a325-e1d18bc38932	Warpaint London PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
46941645-121b-4858-adc7-f136ca19c309	W. R. Berkley Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
f03290fb-77e3-40c1-8aee-a18c71588a78	Wärtsilä Oyj Abp	65d0e4a9-d017-4560-a887-bd1305b826a5
b93e9c97-1a8f-448f-9a33-11a0cf6b21e0	Williams-Sonoma, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
7e3287b9-2a33-48c9-b55d-961e29d99336	W-SCOPE Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
c9de6c90-374f-45fc-be2d-cef4e6e5d536	West Pharmaceutical Services, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
d0828f58-9c69-440c-b653-7ee2fce7260e	Willis Towers Watson Public Limited Company	65d0e4a9-d017-4560-a887-bd1305b826a5
992e8bf4-a95e-4015-b50d-1be4a84a6230	WW International, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
47b09bf0-d551-450f-86c4-1416621622cd	WuXi Biologics (Cayman) Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
f1ac2252-bddd-4417-8f67-6c7f7c91bdc7	Weyerhaeuser Company	65d0e4a9-d017-4560-a887-bd1305b826a5
a9adba6c-d9eb-4b39-b120-b52e0d1900e6	Wynn Resorts, Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
c643dd1c-32fc-484f-ac5c-c57a9f59f5b7	Xcel Energy Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
b17c76c7-68bb-4d3d-b56a-72592f53637c	Exascale Labs Holdings Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
575e8cae-09ac-4e44-87a9-bd46899458a0	XLM	65d0e4a9-d017-4560-a887-bd1305b826a5
586be81a-67eb-464e-afc1-02a9f4fe8943	ExxonMobil Holdings Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
15e5434c-f91d-4873-bf48-676fcd5a0d84	Chiron Real Estate Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
9748abe5-a063-4723-a2a5-44964c950c1e	Xtra Energy Corp.	65d0e4a9-d017-4560-a887-bd1305b826a5
8f41ebd6-2a34-460f-959c-71813df0879d	Xylem Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
6bfd95d3-1fa0-470a-806b-94a45526642a	Block, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
ab1263d5-95ea-4b4e-9e92-9cffc8e16d93	York Space Systems, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
62b084b5-ecdf-46bb-b2e5-b30250aded82	Yum! Brands, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
cd824191-6704-4e58-bc83-3771a0cf99c3	AiRWA Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
8a1cfc5e-4677-4933-bd25-a9c7a653b0cf	ZAZZT	65d0e4a9-d017-4560-a887-bd1305b826a5
fc4fa0c1-2a03-4610-8d75-4bf325453ae0	Zimmer Biomet Holdings, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
56c945d5-6c68-48c6-84e2-aa0aeaa9c397	Zebra Technologies Corporation	65d0e4a9-d017-4560-a887-bd1305b826a5
b54c37c3-9f0d-46f8-841b-18c26ec0e427	Ziff Davis, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
26b9ba94-9db5-4626-ab87-fb002611b234	Zhixin Group Holding Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
6f0cf17a-ed12-4af0-8da1-dbc9c3f9f0f7	Zoom Communications, Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
a3db463c-e369-47b9-b4d7-99f5e4142214	Zecotek Photonics Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
60075c71-f5f9-40da-99af-43ab059b3ad9	ZENKOKU HOSHO Co.,Ltd.	65d0e4a9-d017-4560-a887-bd1305b826a5
b595a90a-9aad-463a-91df-c34edbbe4a36	Zhongsheng Group Holdings Limited	65d0e4a9-d017-4560-a887-bd1305b826a5
74c209d8-54e8-412e-8dc9-64a3d8efc50f	Zoetis Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
5ef2ff52-cec3-49fe-a331-6f3da3ad10b4	Alternative Access First Priority CLO Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
a1d51227-b2e0-47c2-b1fb-0dcd1cbc5550	FT Vest Autocallable Barrier & High Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
374f5cbd-c8a1-4e3b-88a1-bfad45beccd9	iShares Core U.S. Aggregate Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
2b96dcac-cc51-4bed-a814-3ada075582ae	Arrived Homes, LLC	65d0e4a9-d017-4560-a887-bd1305b826a5
d97111c8-b433-4c0e-b6b3-77c0a24afad5	Arrived Homes 3, Llc	65d0e4a9-d017-4560-a887-bd1305b826a5
50ebbb9b-f3a6-44be-91b0-3ff21155f249	Defiance Daily Target 2X Long AMAT ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
d68899bd-a672-4c9a-9d9f-a2061dc543e0	ActivePassive Core Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c7beb44c-5206-410e-9864-32bba70b131f	T-Rex 2x Long Aph Daily Target ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
cb1c3fe7-72ff-4742-92d2-8f6d11eb3063	ActivePassive Intermediate Municipal Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
eb901fea-3bcb-4761-a2d0-6ce6aeb0f1f7	iShares Public Limited Company - iShares Core FTSE 100 UCITS ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
ff75d580-957d-44af-a18e-53b2dc7ccaef	Nicholas Bitcoin Tail ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
e79fdf75-8e4f-4ef3-a8d8-67935104fcc8	Beleave Inc.	65d0e4a9-d017-4560-a887-bd1305b826a5
eeccbe75-a800-401c-9d7d-c458f7b274f8	Vanguard Total Bond Market Index Fund ETF Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
78bfe507-eae3-4144-8dfc-25a0acdefdef	BP p.l.c. ADRhedged	65d0e4a9-d017-4560-a887-bd1305b826a5
85a90889-2724-4594-a5d1-1428203ca5a6	Grayscale Bitcoin Mini Trust ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
fb27138d-e710-4eb5-85ff-ba33b9a2ff3a	Rebuild America ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
221317f3-eead-41a9-9faf-4b16e326bc4d	Breakwave Tanker Shipping ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
95b2027b-d436-41fa-9bbd-403b79ea1db0	Leverage Shares 2X Long CAT Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
b3224121-c599-49bc-9955-1eb120e0bc08	Tradr 2X Short CBRS Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
6899d90f-3ee6-4b19-acfe-eb8d4c6f4be1	Capital Group Global Growth Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
6f1834ad-5a07-4b68-b99e-54376253358a	iShares Global Agriculture Index ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5c3bf510-bf59-4739-93ab-3cc7307eb76e	iShares MSCI China A ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3ed816e5-7f6c-4b3b-aad6-ffdb053f4365	Cox Infrastructure Group, S.A.	65d0e4a9-d017-4560-a887-bd1305b826a5
dbb90bed-0691-430a-b299-ab2be1d97925	Direxion Daily CSCO Bull 2X Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
fbb1d669-8de7-4f1e-8275-c3ba92ef8ace	Cohen & Steers Real Assets Active ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
6b67df4a-39fa-46ed-b5a3-a7dae9aa76b9	Cityfunds I, LLC	65d0e4a9-d017-4560-a887-bd1305b826a5
ffb3803c-e8be-4f4c-8727-2cf50e6e1852	State Street SPDR Dow Jones Industrial Average ETF Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
4e9b2ce4-79cd-4884-b48d-44c011bc6a60	Global X SuperDividend U.S. ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c6d1da8d-ed64-4b04-ba25-b4d07fcffa75	Global X Dow 30 Covered Call ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3804b847-bc3e-4cff-a7ec-ff9b1300e903	FT Vest NASDAQ-100 Dual Directional Buffer ETF - September	65d0e4a9-d017-4560-a887-bd1305b826a5
06547733-d4bd-4c22-be4f-3f4eb6a02572	Global X Nasdaq-100 Income Edge ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
584075a9-6f5b-48e2-a868-f7be71aec1c7	iShares MSCI Emerging Markets ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
e87263a0-2adb-4fa5-8aa2-091308d885e0	State Street SPDR MSCI Emerging Markets Fossil Fuel Reserves Free ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
8903be99-1841-41e6-a92e-a3b8a889d1e3	Legal & General UCITS ETF Plc - L&G Longer Dated All Commodities UCITS ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
6bca09d7-f753-4b5d-9c6e-d064515c870e	First Trust Bloomberg Emerging Market Democracies ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
61371750-3032-425b-be70-9f6929de2381	iShares Enhanced Emerging Markets Active ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
b2934fc1-4785-45fc-b80b-2b9ce00fa7ed	ProShares UltraShort FTSE Europe	65d0e4a9-d017-4560-a887-bd1305b826a5
152ed91d-2447-49cc-850a-baa6ed6fedcd	Grayscale Ethereum Mini Trust ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
a4219597-ceb0-4101-a92f-f3b4f43ead2b	Evolution Solar Corp	65d0e4a9-d017-4560-a887-bd1305b826a5
7106b849-8700-4c76-aa1c-02a8b59a5f67	Eaton Vance High Income Municipal ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
37a87b4e-d197-4f89-abe0-9fd8f431ebf6	ProShares UltraShort MSCI Japan	65d0e4a9-d017-4560-a887-bd1305b826a5
45226f57-b07d-4560-8d03-d5724a7fa67a	iShares MSCI South Korea ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7dcd5f99-f01a-45a3-beaf-7995aa516210	Corgi META 2x Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c5899a3c-d1bb-4019-894b-f9e511233c8d	First Trust Emerging Markets Local Currency Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
8fd3d00f-fd5b-4504-8973-fbb086b71fc1	Fidelity Enhanced International ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
ebd79fb5-90f6-4f8e-b7a0-23445d281e3b	Fidelity U.S. Multifactor ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7b21d689-094b-439d-a7ff-c7ad009a3c89	Franklin Ultra Short Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
d28a4dc4-842e-4853-b8e2-95d5765defa6	First Trust Municipal High Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
64cf367c-8737-471d-b216-d075f34b101d	Invesco CurrencyShares Japanese Yen Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
244f0feb-6be0-4a1b-aa65-072216344ac0	SPDR Gold Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
dc8d083f-d117-4995-bbdf-a7b1fe29fe7b	Nicholas Gold Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f44096b4-b2c4-4e18-b323-60d88843cecd	BrandywineGLOBAL Global Opp Bd USDH IS	65d0e4a9-d017-4560-a887-bd1305b826a5
4bb72682-c309-4bb0-ad61-d9c28bc03e16	Leverage Shares 2X Long GLW Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
16e07ce0-eb65-42c6-a1ef-a33ac7468ac7	Arrived Homes 5, LLC	65d0e4a9-d017-4560-a887-bd1305b826a5
35e19261-e66d-45bf-9150-f66d6841f80b	Franklin Genomic Advancements ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
267a3358-0d9b-4e8e-a8af-1d53395633b8	JPMorgan Nasdaq Hedged Equity Laddered Overlay ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
76b50e05-3ef1-4561-98ac-edf54a52be1e	Corgi U.S. Equities 100% Structured Buffer ETF - June Series	65d0e4a9-d017-4560-a887-bd1305b826a5
cc9d5ceb-ebfa-42a1-b19e-07a79683c179	HSBC Holdings PLC ADRhedged	65d0e4a9-d017-4560-a887-bd1305b826a5
24989b55-95ed-4d77-b935-9a32fc731fdc	Mast HedgeIndex Corporate Arbitrage ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
d90c2f38-1a10-47cb-bc43-1ea4e247192b	iShares iBonds Dec 2034 Term Corporate ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
b2e8e9a3-2fa7-4083-a03f-d2d908e4d995	iShares Bitcoin Trust ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
9dfc1157-af4e-4dfd-b76e-04acf6acb8ec	First Trust International Rising Dividend Achievers ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5411d923-7b3b-4e89-a51c-36600e92b214	iShares 7-10 Year Treasury Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5c0037f4-ef57-458d-8218-f4d0349c719e	Invesco Bloomberg Enhanced Fallen Angels ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
efe13d67-cada-40ea-acad-1efe01b30274	First Trust Dorsey Wright International Focus 5 ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
675faf15-a387-4b54-a249-d0d76e113560	iShares S&P Mid-Cap 400 Growth ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f7a7657b-a638-4476-a38b-b65ec3976490	IN	65d0e4a9-d017-4560-a887-bd1305b826a5
4733a8fe-e755-4302-8616-b67cd5a2414a	Corgi Intc 2x Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
18b11ebd-b015-4673-8470-cd39c801c42f	Main International ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f6686489-e2bd-4c8e-9320-800e4769a92e	Amplify BlackSwan ISWN ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3bb23f6b-2135-4792-a429-cf032d38f611	Ishares Lifepath Target Date 2060 ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
9a2454b7-0a78-40e4-a64a-ef6dc3c6bbb7	IVGAF	65d0e4a9-d017-4560-a887-bd1305b826a5
2812b9fa-8959-4733-851a-ff5e92f7bd3c	ISHARES V PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
fe63acf1-3660-4d3a-a50f-eea17cb76ce7	iShares Russell 2000 ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
16483b84-2236-42a4-aef6-598c659487be	JPMorgan Active Developing Markets Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
e435005f-8ebf-4bde-badc-9a9f00f3ff22	Direxion Daily Junior Gold Miners Index Bear 2X Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
43a21abc-3705-400a-9080-a23369f7455d	JPMorgan Equity Premium Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7ac64b99-4e95-4442-ac81-6bbd76370dd4	Tradr 2X Long JOBY Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
29a269b9-9d19-4c49-ba05-285b1d162c63	Lazard Japanese Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
06ed1e57-d7a0-43a9-b7a2-994b17af5148	iShares iBonds 1-5 Year TIPS Ladder ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
743474f1-c5f9-4bc4-b746-e75646102490	LifeX 2065 Inflation-Protected Longevity Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
18c64a0b-a06c-4b57-adf2-4653942eb1b9	Tradr 2X Short LITE Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
79e37c1e-af49-4f24-bbad-c034fb84800a	Liberty One Tactical Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
a0f74457-661e-4df5-acea-3ac61cf3f242	LeaderSharesTM AlphaFactor US Core Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
892f5f0f-2b88-4be6-acb1-ef27ee180c51	Harbor Long-Short Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7121b71f-ca91-40c5-b10f-004199b3c5c1	MTWIS	65d0e4a9-d017-4560-a887-bd1305b826a5
a2bbc106-cf09-4a8b-9a69-ca5e42caa1c8	Masterworks Vault 3, Llc	65d0e4a9-d017-4560-a887-bd1305b826a5
c1b73fb7-9e30-43e8-93af-b4ededc8efb2	Northern Trust 2046 Tax-Exempt Distributing Ladder ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
02f59924-240f-4d91-a20a-465ab9956f22	Masterworks 287, Llc	65d0e4a9-d017-4560-a887-bd1305b826a5
d59b8724-de03-4ca2-aafa-89007160597f	Masterworks 289, LLC	65d0e4a9-d017-4560-a887-bd1305b826a5
244358bd-5c72-483d-9732-33630d465995	Leverage Shares 2X Long NBIS Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5c21422a-6ff0-42b5-a534-7a2a79fd76f3	Nuveen ESG Small-Cap ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f697ece8-de17-44e9-a7d9-2a1f23272603	Graniteshares 2x Short NVDA Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c1dd2f21-fde6-4ea8-8912-e8cc44cbe3d1	WisdomTree Japan Opportunities Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
40baee6c-5828-463c-a68a-b1b01b88d974	iShares Paris-Aligned Climate Optimized MSCI World ex USA ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
97b0f221-6ddc-4864-b96b-f832067aaad5	Leverage Shares 2X Long PANW Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7c2242e1-79cd-436a-bce8-be3cd3cbdf5c	PGIM S&P 500 Buffer 20 ETF - June	65d0e4a9-d017-4560-a887-bd1305b826a5
f3c3a5e0-275d-4c7a-8742-2ec0038506cd	PGIM Corporate Bond 0-5 Year ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
0bb0c22c-aada-4841-974b-133b5ba57378	Polen 5Perspectives Small-Mid Growth ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
51e47c0c-1e42-4722-8fe6-585f803d459d	Innovator U.S. Equity Power Buffer ETF - January	65d0e4a9-d017-4560-a887-bd1305b826a5
759c0d85-92e3-4b1d-b552-ecf4e751b92f	PGIM S&P 500 Max Buffer ETF - April	65d0e4a9-d017-4560-a887-bd1305b826a5
8b7da7b4-3d82-4e5d-9559-314729e9e0a9	Purpose Investments Inc - Purpose XRP ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f5da467a-f94a-4fbb-8d26-60a604463ee8	AdvisorShares Psychedelics ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
fc77acf7-433a-4126-be7f-efc993a3a5dc	Qualivian Focus Fund ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
505730da-6cd4-442e-bbcf-ceafb29c5792	Innovator Nasdaq-100 Managed Floor ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
6c4da19c-cf51-4cf2-91c3-1287d050f183	ProShares UltraShort QQQ Mega	65d0e4a9-d017-4560-a887-bd1305b826a5
550e9181-047f-4de1-b96c-defd535c66cf	Invesco QQQ Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
d24f4168-fcef-426a-af7a-e0307ec9809c	NEOS NASDAQ-100(R) High Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
131bf3df-8c40-43d4-abf1-4b6347540d11	PIMCO RAFI ESG U.S. ETF PIMCO RAFI ESG U.S. ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
47ae2c60-c81d-4863-86ff-3078305d958a	Russell Investments Emerging Markets Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
bef4dd7f-d3a8-4171-9163-0c56d353fe1d	GBP/INR	0db01943-12bf-4fce-92b7-92139c54eae2
d8ad204a-6dd9-4316-a9f7-24e7c2a8eac7	RSE Archive, LLC - Membership Interests Series - 00Brady 2000 Tom Brady Rookie Card Fund	65d0e4a9-d017-4560-a887-bd1305b826a5
cbda16a8-bdce-4f41-a51c-9dcbd0b7c8ee	Invesco S&P 500 Equal Weight Financials ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
8e7202b9-c4bf-42f5-ab03-0f65da644ad4	RSE COLLECTION LLC - MEMBERSHIP INT SER #105.ETH	65d0e4a9-d017-4560-a887-bd1305b826a5
d9be7529-818c-483c-ae9e-a1e5a56fe115	Schwab International Small-Cap Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
85ffd135-ad52-44fe-9841-d4d6a14619ea	Schwab U.S. Dividend Equity ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5cfd820c-4ff1-421a-88e1-7e10d3049be1	Schwab U.S. REIT ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
8794704e-2548-4ba2-b634-218deb552415	Sterling Capital Short Duration Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
165134a0-911f-47fa-9b06-5f2db24325f8	Global X MSCI SuperDividend Emerging Markets ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
25b4686a-a030-4d24-a5a8-fe9fe020054e	Harbor Active Small Cap Growth ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
55e0110f-9b6e-4eb3-ab7b-a0650130fe76	iShares Silver Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
c3d6be30-d086-44f5-bc0c-20c6d803e364	VanEck Semiconductor ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
130912be-c269-45b1-9076-d656c0af17b6	ProShares S&P 500 ex-Health Care ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
27bd9479-b690-43ee-a75f-798ea8f02ada	State Street SPDR S&P 500 ETF Trust	65d0e4a9-d017-4560-a887-bd1305b826a5
1df8c20a-e87f-48a2-9042-53f69bc38e06	SRH REIT Covered Call ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
562b7e55-b108-4d75-8dec-ee5ec52dfeb8	State Street SPDR Nuveen ICE Municipal Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
2730dc24-4575-4f1a-8837-af60c36228c9	AAM Todd International Intrinsic Value ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
488051db-ae3c-4e8a-b8e7-e3fad14c91a8	iShares 20+ Year Treasury Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
b4061bff-b527-4ced-8078-01445bd32cc7	Global X Treasury Bond Enhanced Income ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
25c420b4-1b14-483d-bcd1-3df902316bcc	Motley Fool 100 Index ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3c5ec92a-d65d-4205-9061-a4cc5d6c7b52	Direxion Daily 7-10 Year Treasury Bull 3X Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
ca97dcd4-92b2-4f0c-bf42-58c8d95f68b8	ProShares Ultra Semiconductors	65d0e4a9-d017-4560-a887-bd1305b826a5
bba047dc-acc7-47ca-a75f-98fa7eeb0c4f	Direxion Daily Silver Bull 2X ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
73ffe110-5cd5-423f-922d-407dfe85be5a	F/m US Treasury 2 Year Note ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
7ad5812c-2d15-4088-a0af-4e04fe7aaa76	Virtus Stone Harbor Emerging Markets High Yield Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
9efd7809-11b5-4954-b146-bb06bdc9f37b	Academy Veteran Bond ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
902d38cd-f6f2-4915-95a5-049aa90a07b9	Vanguard U.S. Minimum Volatility ETF ETF Shares	65d0e4a9-d017-4560-a887-bd1305b826a5
9c5c3bdc-bdd6-4732-9afe-be9d49ad1b30	VANECK UCITS ETFS PLC	65d0e4a9-d017-4560-a887-bd1305b826a5
2d4a71ee-f7df-40b2-b39b-f4800238771e	Vident International Equity Strategy ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
e2d79de7-c695-4d92-889d-6fea5e44aaa6	ProShares VIX Short-Term Futures ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5fd8e122-96f0-4e3f-bcae-203e3696a63b	Hartford US Value ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c3b7741e-750c-4b5d-8876-a2097d54fe8e	Vanguard Morningstar Mid-Cap ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
bb13f312-30ee-4fa9-a21e-b85b815031ec	Vanguard S&P 500 ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
71b5414f-76ef-4d73-9cfc-403d6bc2db1b	Vanguard Morningstar Total Stock Market ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
184523d6-a0fd-4237-af23-5d8955ccdf3b	Roundhill Box Spread ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
07d5c80c-426f-4b74-9dc3-9734ab67c2a5	Corgi All Commodities 2x Daily ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
ae6ab737-9b61-4ee6-95c5-081c831ac2c6	State Street SPDR S&P Oil & Gas Equipment & Services ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
97c3750f-d084-49c4-8260-3faa7cfc6f25	State Street Materials Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3f25efde-6658-41e6-948b-b4bbb35425a7	State Street Communication Services Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
c021f278-4e41-4874-bdd5-53daafdec02d	State Street Energy Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
92612bb2-dc36-440c-a6b5-212bf95927fd	State Street Financial Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
a8bf53c8-a89d-4b0a-9b60-dae054d25c3e	State Street Industrial Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
e08d4559-f887-454a-91bb-bb4f9adb2286	State Street Technology Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
5fd67814-aafd-4556-a340-1941e4f8f868	State Street Consumer Staples Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
f1e1a6cd-3541-4496-bb38-2904f0abe901	State Street Real Estate Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
bcdcf501-e4b6-45ce-8814-7582ed0e4ac0	State Street Utilities Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
07f3b80a-a984-4827-95e1-c7e5924525a6	State Street Health Care Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
b921a09e-153c-461e-bebe-c6d574d6292b	State Street Consumer Discretionary Select Sector SPDR ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
60dbfee1-650e-41e8-b5e9-543f4423834d	Invesco S&P MidCap Quality ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
4f4e2906-80e7-4967-8dd7-b4d7aeb47cea	State Street SPDR S&P Software & Services ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
681b7256-21d0-4d1d-870c-83b7f2e2d95d	Global X S&P 500 Covered Call ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
3de25967-2704-463b-a8ba-61a5b0362747	Zacks Earnings Consistent Portfolio ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
ecbb94c6-36c9-448c-8f94-a18bffa62343	The Acquirers Fund ETF	65d0e4a9-d017-4560-a887-bd1305b826a5
49b0f884-4fc0-487a-8df9-d8947744c0af	Adani Ports and Special Economic Zone Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
4e491149-e50e-4b16-986d-c46bd751b272	AMD Industries Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
33b3c743-b542-475f-8419-b3953efb8fcd	Asian Paints Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
e6dbb2e8-f403-445a-9f82-65af044eccc4	Axis Bank Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
14fbd4f5-fc17-47bb-b2c8-ab3a78af744b	Bajaj Finance Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
3e4f82f5-2db8-489f-a745-498593510094	Bharti Airtel Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
880e00c3-5890-4bae-b9a2-946f77dce07b	Dollar Industries Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
6936487b-4115-4a38-9009-ae594bf305f4	Eternal Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
bc404dc5-dbdb-430c-832a-a9f421e77e8d	Goodluck India Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
29757a28-2ffe-465a-a4eb-7bc43922520a	HCL Technologies Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
3be1b773-7e19-40b5-9032-6b135ee645b3	HDFC Bank Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
006b236f-9603-4e19-adb2-6816bf4598dd	Hindustan Unilever Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
4ce7b3fe-8a44-4992-8121-56366db7c7b8	ICICI Bank Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
e4b6be77-2bb1-4a07-8e3e-6b4c49efd32f	Infosys Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
2c48cd91-24a1-4e8d-89d1-76696478aad5	International Conveyors Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
cf3fa89b-b2bd-4529-9666-74306fe78678	ITC Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
439a0d5c-adc6-492a-b4b6-4a2c21e74443	Kotak Mahindra Bank Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
4666386d-9132-497a-a997-4143bd64542e	Life Insurance Corporation of India	b57fb368-bdf4-43f7-836f-4f566891f4e9
1a46031c-a34a-4866-9bd2-d0d83b3f2a7c	Larsen & Toubro Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
7b860aa6-a96a-40f5-b925-dfdf92dc1ef4	Maruti Suzuki India Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
31bf37cb-96f9-4d43-9d41-07c308d31e2e	String Metaverse Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
200d4672-2f2a-4b1d-84e8-79e052dd7f1b	NTPC Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
ee729a8a-b282-4712-85ef-381bc85d7313	Reliance Industries Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
4fd7cd86-0f5e-4c97-bd14-17469fe03000	Sun Pharmaceutical Industries Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
be62b5ab-8955-465b-8117-96dde4c70701	Tata Steel Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
50f53796-13f8-4330-ae0f-9452bed0252d	Tata Consultancy Services Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
a9f5fa9a-a842-4f0f-b547-ff70bca7607b	Titan Company Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
5b71847e-623f-4634-83ac-81e9b9fc879e	UltraTech Cement Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
5a89f9e1-6ebf-4210-bfb2-1fef1b200820	Wipro Limited	b57fb368-bdf4-43f7-836f-4f566891f4e9
2dd9ef26-b721-4216-a23b-5eb8e97bfcae	AUD/USD	0db01943-12bf-4fce-92b7-92139c54eae2
d25bcf7d-9eaa-4fab-8c2b-54f11f4f6fe5	CAD/USD	0db01943-12bf-4fce-92b7-92139c54eae2
d7ae7ba9-ab72-4c8d-824b-7f4a818099ec	CHF/USD	0db01943-12bf-4fce-92b7-92139c54eae2
93454c8d-a40a-462d-8fcb-dbc063c587f4	GBP/USD	0db01943-12bf-4fce-92b7-92139c54eae2
abeeeacb-a6bb-495a-b591-970bc309ef93	INR/USD	0db01943-12bf-4fce-92b7-92139c54eae2
1f5f4861-022b-40dc-936d-ffa1b362e1ef	JPY/USD	0db01943-12bf-4fce-92b7-92139c54eae2
931aac9f-40c4-4dd1-8fc8-57bad5851a5f	NZD/USD	0db01943-12bf-4fce-92b7-92139c54eae2
1886a17a-94d7-4e88-be59-f624f408e489	USD/GBP	0db01943-12bf-4fce-92b7-92139c54eae2
bdae9188-bcd9-4017-86b5-f0e6656a1943	USD/INR	0db01943-12bf-4fce-92b7-92139c54eae2
8aae40c5-f549-4243-9b3b-24cdee4838e4	Cardano USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
4304d601-6925-4e1a-a5a4-d3708e825d82	Avalanche USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
a4cdab7a-7470-45f5-9406-60ddb1947459	Bitcoin Cash USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
cf1ef1ac-f873-4389-9b56-79d47f4c396e	BNB USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
d59f4602-3d4c-4056-bd10-36babaff194e	Bitcoin INR	69ffa8e8-7da8-4b32-ade0-bba926a06866
ba26c221-4449-4fc8-bc11-893b51d67f95	Bitcoin USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
00ef491f-b66c-4f9d-9d7f-3dc619c688e4	Dogecoin USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
452d9461-57fe-4bdf-a5ed-075b84ad141f	Polkadot USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
1397a09c-6717-41ae-a618-756bd02edb95	Ethereum USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
32581f98-9339-40e2-90e0-2eafa660755c	Chainlink USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
dae215d9-bdc2-40e2-a73c-b3809ce850b1	Litecoin USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
4cf84d28-c96d-49f7-9aca-d93a5f531644	Shiba Inu USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
77d17ff9-18c2-4bf8-9e98-7f72544a54d7	Solana USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
9d2e6a20-e004-48ee-a1b5-38c47e163e81	XRP USD	69ffa8e8-7da8-4b32-ade0-bba926a06866
\.


--
-- Data for Name: holdings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.holdings (holding_id, account_id, instrument_id, quantity, average_cost) FROM stdin;
20ea06e3-9c53-41ee-b32d-3a7f0bb53684	d0611598-517d-4901-91a8-b87bfe92fbb1	2bf48323-d9eb-4b44-942b-38914a691008	15	16.53
991be505-39ab-4ca5-a579-fcf802d27cf1	d0611598-517d-4901-91a8-b87bfe92fbb1	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	5	326.57
8a6d7e2d-130c-46fa-ae95-21c95e750537	0efd5c32-bcca-4231-b051-5b5ab6a21b84	4d344b18-1395-473b-b790-6d29e5fe71af	1000000	0.04482
db54e74f-d110-4501-a3d3-18038c5876c1	d2ea7e9a-db84-4459-8f7b-69897b09c44b	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	1000000	326.57
f6d04915-5388-41ab-93ff-991bcb3b59ec	294d2e53-429a-41e2-bcde-9b2cefbf51e8	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	19000000	326.57
123baf47-2e35-40d3-8d9c-fe7bbf2db01c	fc08d227-30bb-46b2-a011-da9bb04e0f34	cd851ef5-0c2a-496f-bcb0-00507df0e8b3	50	6.55
\.


--
-- Data for Name: instruments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.instruments (instrument_id, exchange_id, symbol, asset_class, currency, company_id, tradable) FROM stdin;
4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AAPL	EQUITY	USD	508a4dde-3f39-48d7-ae00-ee3b7099d7a5	t
f060f4ef-f511-427a-beb1-d35635c3eba8	84f9b6b1-36cb-4e0a-8870-b626938caf9a	TSLA	EQUITY	USD	e7f4ebd0-0afb-48ad-b63f-fab85099a3e1	t
eeb20513-8929-4c52-acda-d4531930d1d1	3a8db2d8-9338-46c4-8843-0d67fff0e740	HSBA	EQUITY	GBP	8fc098aa-f157-4374-99f8-e6e91da4a44b	t
5ff2c553-cbe9-4e61-96d6-684821f36d7c	3a8db2d8-9338-46c4-8843-0d67fff0e740	DGE	EQUITY	GBP	54062f58-b6e9-484b-a49f-3344216f2862	t
2c69a230-fed8-4368-8186-e7b5a8095f18	3a8db2d8-9338-46c4-8843-0d67fff0e740	BP	EQUITY	GBP	7af83fb7-956c-4ac5-8b6f-6b4fadb42988	t
936229eb-9550-4398-b38f-7dd99fd78ab8	3a8db2d8-9338-46c4-8843-0d67fff0e740	BARC	EQUITY	GBP	56ca98aa-5ae3-4241-86a6-6ba31b6cfc37	t
9679f81d-86d2-4af5-b562-80d866e38454	3a8db2d8-9338-46c4-8843-0d67fff0e740	NG	EQUITY	GBP	73a07874-f21d-4cfc-9b63-444bfbf46a13	t
65ad6ac5-1e86-42d9-bd4c-5868ef66903c	3a8db2d8-9338-46c4-8843-0d67fff0e740	BATS	EQUITY	GBP	d5b68467-54d3-4179-abf8-93021e1ca180	t
6e7c837d-33f4-4c93-a4df-f956f537b551	84f9b6b1-36cb-4e0a-8870-b626938caf9a	META	EQUITY	USD	32631aa7-4c1b-438e-8480-9b649dcc5c47	t
7d2a527c-723c-4e35-aaf5-50bf1b0d3fee	3a8db2d8-9338-46c4-8843-0d67fff0e740	RIO	EQUITY	GBP	b9e0eaa1-075e-4185-9078-ddbabef1ad53	t
841a9233-7b78-4b91-be30-04a780f02c49	3a8db2d8-9338-46c4-8843-0d67fff0e740	SHEL	EQUITY	GBP	899ef2c8-48ba-459d-a6cc-afa6283444ce	t
99a8c477-cd0d-4ee8-87cc-81b0cf42a778	3a8db2d8-9338-46c4-8843-0d67fff0e740	GSK	EQUITY	GBP	46fa574d-020d-45ce-aa87-14f92831698e	t
ee07369a-07ea-444e-8424-4654df9b70d4	3a8db2d8-9338-46c4-8843-0d67fff0e740	LLOY	EQUITY	GBP	5c511bc9-dc7e-49cc-a52c-3d5c820b70a6	t
89f138b2-7659-434a-86b4-96b366a74ffa	3a8db2d8-9338-46c4-8843-0d67fff0e740	ULVR	EQUITY	GBP	536a2eb2-4bb2-402d-b1c9-c6389b84e784	t
93eb0100-0fe8-4e52-bc75-903da78ee1ec	78229f55-a5e7-4d56-80ad-b42a2d22304d	A	EQUITY	USD	e3b84a1d-ba40-4419-873b-00cc4e32a8c3	t
9185679e-db0c-4c6e-b163-33dd84b2c6c1	78229f55-a5e7-4d56-80ad-b42a2d22304d	AA	EQUITY	USD	a26c4d3a-6b3e-408a-bbe8-b9025c796805	t
5bbfffb9-5045-4084-a42d-9d075050f033	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AACG	EQUITY	USD	caa1fafb-8fac-4f94-b413-e86bd7c6d05f	t
2b52e3d5-f353-4e59-8d65-ca8cdd073a15	d0e72bda-a80b-4248-8822-8282d3b87d08	AACI	EQUITY	USD	74760382-4162-4605-89e3-547aecbaa80c	t
b59568bf-7bb1-4bc2-b2bb-1b0531a94ba6	d0e72bda-a80b-4248-8822-8282d3b87d08	AACO	EQUITY	USD	ec57524e-0993-48b1-bf7f-88c291488183	t
a430d8fe-fa46-4239-824c-c3c6d117567f	d0e72bda-a80b-4248-8822-8282d3b87d08	AACP	EQUITY	USD	0cbcc382-3409-4aa9-a2ed-ba9eb07f072f	t
205af16e-4c0c-40e7-aa28-510228116fc3	d0e72bda-a80b-4248-8822-8282d3b87d08	AACPW	EQUITY	USD	0cbcc382-3409-4aa9-a2ed-ba9eb07f072f	t
dafb2126-8a83-45bc-8ca4-15f97515e887	128f07df-b765-42cb-9420-3ffc8145ecc9	AAL	EQUITY	USD	c6119938-87db-4013-81c3-be3cb63ffb09	t
7665d048-bf4d-4503-9969-a2b57217c157	d0e72bda-a80b-4248-8822-8282d3b87d08	AAME	EQUITY	USD	daa3fa49-b457-4603-8a2b-8899277f9658	t
d487d4cc-a510-46d7-b34a-0fd7561ac96e	d0e72bda-a80b-4248-8822-8282d3b87d08	AAOI	EQUITY	USD	0c6561c2-5e9a-41fe-b079-a6c067814fe2	t
6df942cf-bf17-4647-9d67-676962f3967e	128f07df-b765-42cb-9420-3ffc8145ecc9	AAON	EQUITY	USD	19312c12-1577-42a4-b510-d123f78bb5b2	t
cbf5719f-a16d-4040-900a-2c601d152756	78229f55-a5e7-4d56-80ad-b42a2d22304d	AAP	EQUITY	USD	c09a97d8-9426-422e-82a5-442ec04cf7c4	t
41a3bce9-9c9f-49d2-94ba-353b36445ec0	128f07df-b765-42cb-9420-3ffc8145ecc9	AAPL	EQUITY	USD	0338753a-f834-4933-90c9-d20541bb3619	t
7bbc6287-6e34-4412-bc46-0d4ab9f3d136	128f07df-b765-42cb-9420-3ffc8145ecc9	AARD	EQUITY	USD	51bdca23-69df-4b01-a776-3a23021c3d54	t
1aa95aa5-2ed6-4e30-9eba-791949468e77	258bd190-fdf8-4958-8fab-fe6ca772615b	AARTY	EQUITY	USD	dafb4b96-e0f8-440f-a16f-3138e48025db	t
641a15b3-d436-49b4-a09f-18a01cebe280	258bd190-fdf8-4958-8fab-fe6ca772615b	AAXBF	EQUITY	USD	086c924e-dbe4-4cdc-8095-f4cc027c26fb	t
165c5e73-2e28-49c0-a846-f4248d6e6073	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABAT	EQUITY	USD	059444d4-a931-4304-85c9-2c2ad02082a6	t
cc368717-7a05-4f7a-a3aa-90a10acd241f	78229f55-a5e7-4d56-80ad-b42a2d22304d	ABBV	EQUITY	USD	965b7a1c-9b2b-4a3f-b24a-591ec3a00a83	t
6d2ab0f0-b6a7-42dd-b2db-ceaae148e83b	128f07df-b765-42cb-9420-3ffc8145ecc9	ABCL	EQUITY	USD	908ebf16-38c9-4403-90a2-d8a2c0fcbdfc	t
c4b709c5-f61b-4f90-99ff-1c6f545a46c2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABEO	EQUITY	USD	f80efeb9-2ca7-4f36-8258-f0065420c9a5	t
e2599cb6-2b7e-4469-bde6-f6a3e034f52c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABLV	EQUITY	USD	5427f1d4-e28c-4e07-9c45-3457b9b3a083	t
40ecf32c-754c-4c7d-b696-8f664b4fe792	128f07df-b765-42cb-9420-3ffc8145ecc9	ABOS	EQUITY	USD	7b95b1d9-07cd-46ec-8ab7-6900708e5886	t
2adf9717-0d84-4624-987f-24ec5d0ce667	128f07df-b765-42cb-9420-3ffc8145ecc9	ABSI	EQUITY	USD	5bddcee6-b227-47e7-b034-42e085fc766f	t
bdf30b8e-7849-4cce-84b9-de124e3a539b	78229f55-a5e7-4d56-80ad-b42a2d22304d	ABT	EQUITY	USD	d4ddd297-29b0-46fd-9073-3cd42b784b09	t
2b5d26dc-5f21-42e3-89ab-7171f4048a82	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABTC	EQUITY	USD	3e09bce3-a3c5-40ed-b515-11437dadf4a4	t
29370a32-26fc-450f-bebd-910c3fe37afa	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABTS	EQUITY	USD	36516f2c-005a-4109-acd2-073274a995ac	t
f0f4fe91-ebdb-4a34-88d1-278e3585b58a	128f07df-b765-42cb-9420-3ffc8145ecc9	ABUS	EQUITY	USD	46ebcbbb-3056-44c2-a779-9812fa875a3a	t
f1cc5262-1166-41de-9c5b-f2a44e8fc2ff	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ABVC	EQUITY	USD	65c604fa-4607-4053-bf54-02225ad3d534	t
d8017a97-bce2-4335-9a1e-df793bb9171c	d0e72bda-a80b-4248-8822-8282d3b87d08	ABVX	EQUITY	USD	b5837594-a67a-4a15-bf05-f75849d53cc7	t
a61ec13a-6895-4902-b815-5a1efb1a8f0f	d0e72bda-a80b-4248-8822-8282d3b87d08	ACAA	EQUITY	USD	00caa2d9-2fb5-4b16-abda-a2fead07f18f	t
0e1c9f2d-81c2-4299-b395-a5248c4e37fa	128f07df-b765-42cb-9420-3ffc8145ecc9	ACAD	EQUITY	USD	9c2caa58-ca99-4167-ae43-6db757b512fd	t
57f4fa98-6ca3-46c0-89bd-1ab0d2e9a103	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACB	EQUITY	USD	7c044446-d3b8-41ce-81af-68735a9290e4	t
0b10e7bc-3e5a-4bef-9eee-6be2f3a4ecea	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACCL	EQUITY	USD	971759b9-59c8-4ee2-a4be-210f697ba4e9	t
c18fcbc4-8e73-4ea4-bf6f-35b682787870	128f07df-b765-42cb-9420-3ffc8145ecc9	ACCV	EQUITY	USD	b590ae78-4127-4321-acd3-c6a194383998	t
ed55e479-ac26-4cf6-b2fe-701faf95590e	128f07df-b765-42cb-9420-3ffc8145ecc9	ACDC	EQUITY	USD	fbbcdf7e-62ba-44d8-a3de-45920ab1b134	t
3088c0cb-a650-40ce-8969-e4566e7a1ce2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACET	EQUITY	USD	f896e6b8-bc36-4835-aa71-eb8e3608b7d2	t
e6f0879f-2fdf-4abd-b0b0-89a0cbfca187	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACFN	EQUITY	USD	53b99929-39ee-436c-acff-156d149c6ee0	t
666a3de0-ccf9-44c5-bea0-71debcd26c3d	d0e72bda-a80b-4248-8822-8282d3b87d08	ACGC	EQUITY	USD	ba945c59-75ea-407a-8712-00b51f12114c	t
25698837-ceca-49f0-a17b-a8f4d7e6f7fa	128f07df-b765-42cb-9420-3ffc8145ecc9	ACGL	EQUITY	USD	73852a69-3ca4-40fd-9d48-f36e421b2697	t
ff1b48ea-d819-4b65-8bd9-cfcda9b8ffeb	128f07df-b765-42cb-9420-3ffc8145ecc9	ACHC	EQUITY	USD	c2eb2c4b-bc07-4c06-8d33-6653344bbbdf	t
45ad5a5a-a322-427a-8610-1ac790d5e5ec	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACIC	EQUITY	USD	41df625d-2f71-42ca-8be4-894aa6a5b06f	t
926bc1de-c2e2-48c7-b0a8-c38a03bb9f8e	d0e72bda-a80b-4248-8822-8282d3b87d08	ACIU	EQUITY	USD	c10f596b-de24-4628-9e5d-59edc6b0bc61	t
7599fe5d-a29a-4d5a-af0f-35528cc1624b	128f07df-b765-42cb-9420-3ffc8145ecc9	ACIW	EQUITY	USD	bc258126-9508-448d-b397-98e92f9da39a	t
28da356c-3faf-40c9-b42a-3f5fc83b6772	128f07df-b765-42cb-9420-3ffc8145ecc9	ACLS	EQUITY	USD	8a62ae78-f12e-46d7-a35d-c024d98b035d	t
2c439f05-0ff9-4df0-972f-53ce4487c9fd	d0e72bda-a80b-4248-8822-8282d3b87d08	ACMR	EQUITY	USD	ff784fc7-8eb1-48b4-833b-6bfb9da03776	t
913f1144-d99a-469d-9c77-97142328ccad	78229f55-a5e7-4d56-80ad-b42a2d22304d	ACN	EQUITY	USD	775c31ad-bb45-4ab8-acc8-fed9c280930c	t
aa1f829a-7c62-48ab-a5e1-436711e67af7	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACNB	EQUITY	USD	99529028-9ffd-454d-89bb-be5f9ff239d7	t
1195bfeb-5d34-4918-8680-a0838900a139	d0e72bda-a80b-4248-8822-8282d3b87d08	ACNT	EQUITY	USD	cf0b9aa3-8d37-4a67-8bad-9fe88aed3df7	t
d1c4b855-e9f0-4e15-a829-1c9d24c26ac8	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACOG	EQUITY	USD	0919d984-1336-4682-b631-1c90cf6f2251	t
70ac6fde-36a4-4f02-b8e0-2780da4bf582	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACON	EQUITY	USD	b651cece-b794-4629-a0a6-4d109a3d5e91	t
1bd2d25c-bfa1-47c8-b719-5c09cb9a3650	128f07df-b765-42cb-9420-3ffc8145ecc9	ACRS	EQUITY	USD	37e49be1-d6b3-46a4-b2dc-bd66d745220e	t
63a6ba95-3045-4104-b386-6ef2dce492fa	d0e72bda-a80b-4248-8822-8282d3b87d08	ACRV	EQUITY	USD	2cf698ae-1ab9-43b6-826d-c1839279ecca	t
452a40ac-d1ba-4296-a8cb-f61b3c34890d	128f07df-b765-42cb-9420-3ffc8145ecc9	ACT	EQUITY	USD	bf4d2537-1df3-4af0-bb19-5ed3761f241c	t
d0936c40-2884-4ccf-9b54-458ac229e89c	128f07df-b765-42cb-9420-3ffc8145ecc9	ACTG	EQUITY	USD	435f4b79-34a4-45e1-9809-5b5da6b9f563	t
e179f61f-94c7-43e3-8dd8-00c6d8210170	d0e72bda-a80b-4248-8822-8282d3b87d08	ACTU	EQUITY	USD	669326d1-5a77-4216-84bf-4e0b8f61a559	t
f883cf1f-1dbe-49db-961e-3afee8d423bb	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ACXP	EQUITY	USD	7bb0340d-e099-4a56-af17-c55e0382f5a5	t
63daaf57-5a22-45d3-a6ce-4a422d9593ea	d0e72bda-a80b-4248-8822-8282d3b87d08	ADAC	EQUITY	USD	a3a024ba-d6b7-46f3-8f07-ab9d1c355713	t
a8f1d11d-6961-47a2-8186-20b23a8c08d8	d0e72bda-a80b-4248-8822-8282d3b87d08	ADAG	EQUITY	USD	7ff23897-9f90-4298-ac34-5b395468da6b	t
578120be-fd89-45f2-85d2-814d62b0557e	128f07df-b765-42cb-9420-3ffc8145ecc9	ADAM	EQUITY	USD	e065c71d-1c0f-40cb-855b-e71108ff5864	t
a512a55a-5b06-49a6-bb2b-4bc4a3db798c	128f07df-b765-42cb-9420-3ffc8145ecc9	ADBE	EQUITY	USD	b56fef21-03bd-4eaf-8102-d7a32faa58b1	t
89abb3e1-e1e7-4887-93ad-dc22be03caeb	d0e72bda-a80b-4248-8822-8282d3b87d08	ADBT	EQUITY	USD	83c77e56-e89f-4334-9e84-ddaec523853e	t
3baac2df-bec7-47f1-8a9c-afea29cb05c8	128f07df-b765-42cb-9420-3ffc8145ecc9	ADEA	EQUITY	USD	820be2b3-1dba-4a7c-85f8-6f4064bebc73	t
65f2f088-101b-4bf9-8eee-eb9fd8e8afdf	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ADGM	EQUITY	USD	09d6abfb-65ef-407c-b0c7-ce65bc0b1d9b	t
47edc090-d7a8-4750-a79e-9916540fdb8d	128f07df-b765-42cb-9420-3ffc8145ecc9	ADI	EQUITY	USD	5783ba61-93b7-439d-9e8d-379835fff3c3	t
6e469721-0b43-4664-9dcf-8f2bd36646c5	78229f55-a5e7-4d56-80ad-b42a2d22304d	ADM	EQUITY	USD	73cea8c9-6ff8-4b52-b02f-1a3d042dad99	t
dda4fdff-381d-4f4c-a57c-b1e47b1eda1a	d0e72bda-a80b-4248-8822-8282d3b87d08	ADMA	EQUITY	USD	8440b32b-b9f1-4708-abf5-3448cf38a11b	t
311005a4-968e-4919-9acd-63877825cca1	128f07df-b765-42cb-9420-3ffc8145ecc9	ADP	EQUITY	USD	ff9b964b-f689-4714-b30c-907fd22a7d09	t
17cc8fb1-3d63-4fe5-9552-5e483401ddf1	128f07df-b765-42cb-9420-3ffc8145ecc9	ADPT	EQUITY	USD	cccebd26-b1f8-41c1-ba90-5745ffedbce2	t
c49a91bf-74e1-4ae3-af40-f75206e80eac	128f07df-b765-42cb-9420-3ffc8145ecc9	ADRX	EQUITY	USD	334602c3-1991-4e6c-9a8e-ded4e88639bc	t
658058e0-6aff-4dab-9226-535be5e7607c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ADSE	EQUITY	USD	7378000d-26d3-4739-b3aa-db131e2541dd	t
455b631e-3af9-4735-ab4a-0b3d7d84eb80	128f07df-b765-42cb-9420-3ffc8145ecc9	ADSK	EQUITY	USD	f0998da0-1819-40a0-be5d-4bc8a4ae52a6	t
1cc9e133-eac2-4519-a395-c5aaa093af7f	258bd190-fdf8-4958-8fab-fe6ca772615b	ADTC	EQUITY	USD	f7bb3a15-3d7d-4bb5-bf5e-97b79d4096e7	t
bfa6a576-08bb-4397-aa48-28dc5c0d8395	128f07df-b765-42cb-9420-3ffc8145ecc9	ADTN	EQUITY	USD	199cd676-0fb4-44f7-b744-1bf3dafa298a	t
89c7eb96-bb9d-4073-868e-a22b6dfba71b	258bd190-fdf8-4958-8fab-fe6ca772615b	ADTTF	EQUITY	USD	755e640b-ee3f-48cf-8c5f-9324f3cd6c0d	t
b0f5daf0-bcc1-4cf9-b6e7-1442842fd5a3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ADUR	EQUITY	USD	0094cb64-3998-4286-bba7-a83b136cbf16	t
d033a515-a5a9-4831-9d68-7e51581694c9	128f07df-b765-42cb-9420-3ffc8145ecc9	ADUS	EQUITY	USD	b24682da-2344-4749-b79b-6d44047a86a2	t
653932a8-3a0a-4f38-8fef-b758f5d8a5ed	128f07df-b765-42cb-9420-3ffc8145ecc9	ADV	EQUITY	USD	bb599884-855f-4ac0-a4ca-f02737988d34	t
f678cd2b-5121-4b3b-8da3-e81db7a56e5f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ADVB	EQUITY	USD	d2934cda-3a08-4577-93db-3c89afab3c0a	t
a03f8008-d9ac-47b5-b887-83407fcc79be	258bd190-fdf8-4958-8fab-fe6ca772615b	ADWYF	EQUITY	USD	3b28edd1-c073-49db-abec-026038c9ac02	t
3f2cb6b3-f656-43ac-bee0-d88758dc3bc9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ADXN	EQUITY	USD	8722a4d7-9c89-44e8-b791-50c0fdbecbbb	t
5868d930-76fc-4efe-8fec-93ecce2e54f3	d0e72bda-a80b-4248-8822-8282d3b87d08	AEAQ	EQUITY	USD	589069a2-a46c-47e6-8138-2d4b011c6e72	t
b976d34c-a81a-422c-88b7-2a90d148e139	128f07df-b765-42cb-9420-3ffc8145ecc9	AEBI	EQUITY	USD	34027e2e-5bea-495e-a8e3-a4b596e984bb	t
c446c92b-d1ec-4f72-b982-d8acb49b54fb	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEC	EQUITY	USD	8626b68a-f129-471f-b559-92ea7cab4ee2	t
469a156f-cd3e-4f68-a1d4-ffc170d7783e	78229f55-a5e7-4d56-80ad-b42a2d22304d	AEE	EQUITY	USD	e3ed5717-d86b-462d-9db5-a20b82d80573	t
6efc31cb-ff28-456f-b0e8-474b351fccb9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEHL	EQUITY	USD	f99f9fda-1324-4d81-96bd-f513bdaf7475	t
0b0b3aa9-20a1-4fe4-bf42-538ef45de5a9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEHR	EQUITY	USD	1463f050-16bc-47e9-bc95-d5601cea8e6b	t
2aff09e4-c400-4047-9308-ff6e129e81bd	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEI	EQUITY	USD	64cff34d-8e42-4779-b2d3-0dd8b02df0cf	t
3e2b9dcb-6943-4956-bf23-313510c8c53e	128f07df-b765-42cb-9420-3ffc8145ecc9	AEIS	EQUITY	USD	31f4de94-708e-488d-817e-3a94ec0d1ed1	t
f048a009-34ce-497f-a18c-c66286e1350f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEMD	EQUITY	USD	07d09e05-7319-4bda-9620-4d8808223081	t
2a2009ef-5775-4779-af6c-ebbf32a18880	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AENT	EQUITY	USD	f99a7959-2907-4305-be0a-5cc2c6f6ee88	t
7ecc7fff-9357-4478-98e3-e24c1b34ee51	128f07df-b765-42cb-9420-3ffc8145ecc9	AEP	EQUITY	USD	9aca8506-d145-4f46-ae4f-0b35b3cfde9c	t
46aa2ce9-5a36-4539-b5e7-48ca0474200f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AERT	EQUITY	USD	809d59b0-332d-47b8-a81b-8e32b9055a7a	t
e6b74ad0-1704-4ded-9533-c6f3efe5464e	78229f55-a5e7-4d56-80ad-b42a2d22304d	AES	EQUITY	USD	af6e98bb-8370-4b18-a8ac-881e5a0b89ce	t
bce9a36c-17f3-44d0-961b-0fdc15d36b97	d0e72bda-a80b-4248-8822-8282d3b87d08	AESP	EQUITY	USD	7bf1da9b-6bc1-479f-b55f-ba400b78acc2	t
7f0ca104-ae29-4650-90fa-8226e73d1370	128f07df-b765-42cb-9420-3ffc8145ecc9	AETR	EQUITY	USD	d7d36402-b741-4fbd-b1b2-89099ce6afb3	t
751c8b31-7a0c-4b79-81e7-79499a32c5a3	258bd190-fdf8-4958-8fab-fe6ca772615b	AEUSF	EQUITY	USD	33e3bd3e-30d2-4c8d-a0c0-576b1f39a19d	t
4cc462bc-9cf2-4bc2-8bf3-a071e57db87c	db939731-a169-4b75-b7e3-c5f65b75881a	AEUXF	EQUITY	USD	93d79162-d703-48a9-9da6-7793c9c6b9d5	t
0798d5f5-5ab3-442e-ad75-d0248c6ea2be	128f07df-b765-42cb-9420-3ffc8145ecc9	AEVA	EQUITY	USD	1141d989-108a-4a0c-a869-7b67a7564e2b	t
2c9c3d5a-47e7-4e70-9c6d-e71032bfebb2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AEYE	EQUITY	USD	880badbe-b40e-4668-b9a6-91486b32a285	t
785b2454-3a27-4532-9747-4dc1a12b25e0	d0e72bda-a80b-4248-8822-8282d3b87d08	AFCG	EQUITY	USD	d1ab9d50-f6da-4b16-8172-716c0b970a5a	t
7ba29100-efe3-4a33-b240-5c68da0e2a98	258bd190-fdf8-4958-8fab-fe6ca772615b	AFGVY	EQUITY	USD	a3855fea-9c16-46fe-8177-034b7011b42f	t
6255bd3c-27c8-403a-84cf-66d8f2d8123b	d0e72bda-a80b-4248-8822-8282d3b87d08	AFJK	EQUITY	USD	f2e9a879-4864-4de0-a0a5-5a662fde2e55	t
f36abae2-6c5c-4b50-8ec4-cbd4be1658a1	78229f55-a5e7-4d56-80ad-b42a2d22304d	AFL	EQUITY	USD	756780da-ff4a-40c9-909f-853404cb01fc	t
66de30f2-b73b-47f6-9e1b-d81729895642	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AFRI	EQUITY	USD	15be9d8c-85da-4650-95cd-194008fd6497	t
d30311be-7a35-4ae6-b5fd-8caa890f3fc2	128f07df-b765-42cb-9420-3ffc8145ecc9	AFRM	EQUITY	USD	ae74f1d0-0a09-4c91-88a2-6ae1881d19b1	t
8153cf14-01d4-4975-b76e-e2af8bf0008d	128f07df-b765-42cb-9420-3ffc8145ecc9	AFYA	EQUITY	USD	7638f6af-2499-4d09-84e5-e7f71f9f233d	t
a5ec240f-27f7-4470-acca-7bd67c9c72ec	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AGCC	EQUITY	USD	7f4f26cb-971c-4898-b06b-2aac301b6188	t
6a4ea64d-4b03-4a96-ae1b-3ee3a75135d3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AGEN	EQUITY	USD	93c1bf2a-6d1d-4888-86c1-fe0a9b106475	t
66dda602-fdae-440d-ab06-45274b999822	d0e72bda-a80b-4248-8822-8282d3b87d08	AGH	EQUITY	USD	24e3b5a2-7757-431e-8c83-ef96f2278146	t
73649183-d343-4beb-a3ab-624b085960c1	128f07df-b765-42cb-9420-3ffc8145ecc9	AGIO	EQUITY	USD	818f6237-8700-452d-9c66-73173f9e1810	t
2b40c2f5-4906-42a4-83eb-eafce52443ad	d0e72bda-a80b-4248-8822-8282d3b87d08	AGLT	EQUITY	USD	f060246d-456c-4164-8731-c8d9bf442af2	t
a0c8d959-b75c-421a-8b86-a6dbfef46db1	128f07df-b765-42cb-9420-3ffc8145ecc9	AGMB	EQUITY	USD	741ee8ec-949c-484c-aab3-42a7f1a60814	t
9abf71cf-6b3a-4094-b9f0-4d2016234448	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AGMH	EQUITY	USD	0bfe4d39-f88f-474c-a7a2-d40efcfb2059	t
e9d40d8b-317d-401b-843a-1a95afde9da7	128f07df-b765-42cb-9420-3ffc8145ecc9	AGNC	EQUITY	USD	c797aafe-b0e5-4ae7-a1bc-b8651f4abcd8	t
706f737f-01ae-401d-a5af-0002a4eee2c4	d0e72bda-a80b-4248-8822-8282d3b87d08	AGNT	EQUITY	USD	278118cc-170f-4fff-ac91-5f628f8d2cab	t
993428b0-05c2-4d40-abe7-f65f2af1422f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AGPU	EQUITY	USD	7058765b-74b3-4738-9180-b01383a1c001	t
c5bfe062-7cbf-45b0-92d1-151de6a012ee	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AGRZ	EQUITY	USD	054a623a-b343-4e2c-9f3e-539b849e0188	t
03d09ba1-7413-445c-81c9-a8c52344cf62	128f07df-b765-42cb-9420-3ffc8145ecc9	AGYS	EQUITY	USD	9f8bf41a-0547-4604-8464-8c2090ecb55a	t
57abb3d5-f3ee-4fd5-a6e0-bc7667d6aa93	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AHCO	EQUITY	USD	d37276d4-651b-4468-82c3-05867a941f85	t
62f7f6cd-e174-4cd5-ae5e-941414d334a3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AHG	EQUITY	USD	3ccf87d6-0f49-48b5-8b84-63e583307722	t
7583cc7e-624a-456a-ab96-a5b0a931e01d	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AHMA	EQUITY	USD	c22dfe91-a635-4ecd-ae29-80085bbe8296	t
bab9031b-ebd8-4d85-b5d8-e8e9b0846f3d	d0e72bda-a80b-4248-8822-8282d3b87d08	AIAI	EQUITY	USD	e13e3301-6bed-4ed0-9188-b003d5a9e099	t
5394f750-3674-49c7-9fb9-1878c5cb47b4	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIBZ	EQUITY	USD	31810c93-82f6-444a-b70c-a7dd29e2b786	t
a929a7eb-09f4-4506-bff4-ebb58afd27e7	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIDX	EQUITY	USD	bec50eb8-0d89-4ba5-9a5d-40c6fcbd27e1	t
fd644ebe-e07b-4a5d-b55a-70f3a2ac69a5	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIFA	EQUITY	USD	757360d5-e1a1-4eaf-829d-73753c8ba94e	t
d5b1028f-f2ac-4c6e-b9a2-01a16a6c224e	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIFC	EQUITY	USD	f2ab85cc-2c32-41ea-bfe2-314ea23ae8ca	t
e99dc852-015a-492d-be12-a6346053802f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIFF	EQUITY	USD	d380859c-517b-464f-9dbe-c19ab6a07165	t
c2b25bd0-a399-4278-b1f3-0be22a5f26f2	128f07df-b765-42cb-9420-3ffc8145ecc9	AIFU	EQUITY	USD	1465d9ca-d0ed-4ad4-ae60-a3d8b2154559	t
7ecc31f7-abe0-4347-9f2a-7f3d27ffd9f9	78229f55-a5e7-4d56-80ad-b42a2d22304d	AIG	EQUITY	USD	f0276a59-31d1-4f88-a56c-c253a26f6dc1	t
2025dc61-c3e9-47e5-8797-68105ea8e5b8	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIIO	EQUITY	USD	cfb27a38-e675-4ffc-ad89-5aa4c17bf320	t
cf56c566-a254-4036-804d-8434279e5f68	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIIR	EQUITY	USD	d33f8294-60b2-4a92-a638-763a4f6d5b63	t
68c40630-9c4d-42c1-a1bf-29f5a04d4564	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIMD	EQUITY	USD	8879057f-67f6-4ae4-8c46-bb0d299b2f9d	t
6af4b961-0bfe-483a-ae54-0b81b022ba2e	258bd190-fdf8-4958-8fab-fe6ca772615b	AIMFF	EQUITY	USD	b2af700a-9b8b-4418-859b-2c43262293eb	t
a9f6cc13-d1a3-468b-8ac3-cb26ae1895d4	78229f55-a5e7-4d56-80ad-b42a2d22304d	AIO	EQUITY	USD	6911e535-c971-4d3e-aa5e-4a4e037c9077	t
a768a684-27cc-42ba-b274-327eefdf1464	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIOK	EQUITY	USD	c86b6768-3cb7-4d5b-b5a2-e8d1a2a18422	t
df460b6b-f882-44bd-9f2d-7772e7732e07	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIOS	EQUITY	USD	e194c146-182f-4b49-9372-089aa3529e44	t
e7bd691f-8c16-4759-bb08-5002048c39e3	d0e72bda-a80b-4248-8822-8282d3b87d08	AIOT	EQUITY	USD	4fc9a3b1-9119-41d2-bb4d-9ea8a7e1d1cf	t
5e0ff380-e50b-4870-9acb-190ff1a9b9da	d0e72bda-a80b-4248-8822-8282d3b87d08	AIP	EQUITY	USD	523f5acc-52d8-458f-bc28-da374f1a0143	t
80d042b4-ac67-421b-8416-62dc6e7814a1	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIRE	EQUITY	USD	6f4095aa-8877-40b9-91bf-0d30fdb15f89	t
5a6e0cf6-eea3-4c37-b5c1-04e6062e142a	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIRG	EQUITY	USD	3208849b-7163-4d56-90a5-486b7e756995	t
e84e81aa-d5e8-49f2-b6d4-f492a936d0ae	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIRJ	EQUITY	USD	d05a31d7-40fe-4d37-9c33-a414a33e1214	t
55f38e98-6cea-4ee4-b1b9-dad9950eadb3	d0e72bda-a80b-4248-8822-8282d3b87d08	AIRO	EQUITY	USD	c0981961-48f4-4b4b-9a3a-7527fe5b0e23	t
738ffc16-8c0d-4ea5-b1c4-4771abf1fa2d	d0e72bda-a80b-4248-8822-8282d3b87d08	AIRS	EQUITY	USD	abf85539-0bb3-4b58-a9bd-a52eae0452d1	t
092f111a-47a7-458d-b290-03e30da53bcf	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AIRT	EQUITY	USD	75c69b70-fb15-4ab7-9b01-471ed0536e78	t
3f95d642-121a-4224-8299-f96e9a978704	d0e72bda-a80b-4248-8822-8282d3b87d08	AISP	EQUITY	USD	4a84cf47-19a2-4901-9025-fb87791caec3	t
77f85911-a1c2-48d4-870a-b02544e98f11	d0e72bda-a80b-4248-8822-8282d3b87d08	AIXI	EQUITY	USD	9c280147-68be-4c16-b29a-64065af73086	t
a29cb01f-a80e-441e-8570-da1748edceef	78229f55-a5e7-4d56-80ad-b42a2d22304d	AIZ	EQUITY	USD	e563018b-b3a9-44ca-b527-009b0cd2e398	t
a076f064-49bb-4252-a4d1-82bcd03673c2	78229f55-a5e7-4d56-80ad-b42a2d22304d	AJG	EQUITY	USD	9bfc9acc-e7d6-4ad9-ada7-f42917ec92f1	t
7e4a80df-8020-46ce-b0d8-2f2354faedd8	128f07df-b765-42cb-9420-3ffc8145ecc9	AKAM	EQUITY	USD	b0bd1693-804e-41db-a638-80f8f4398a31	t
d44dd233-50aa-43d3-8368-77b94f144d1a	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AKAN	EQUITY	USD	d1d4deaa-0b0c-431c-9a58-2c3f3134e889	t
6538c94e-75d4-4a4b-b51e-91ce7b633bd6	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AKBA	EQUITY	USD	75550207-9234-4ea8-b567-3b5b4660f66e	t
56ecff6b-5ca1-452a-8382-c9de1bb37f9d	128f07df-b765-42cb-9420-3ffc8145ecc9	AKTS	EQUITY	USD	c6bd1392-9f59-4ca4-b8d6-61a2c54b76f6	t
351a3b1d-48cc-4a03-996e-af6340a9264a	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AKTX	EQUITY	USD	0206488a-2519-47dc-9e6b-9b394c602a4c	t
7df36c2d-a561-4509-9fb2-c45b04f54a8c	128f07df-b765-42cb-9420-3ffc8145ecc9	ALAB	EQUITY	USD	1e23ed35-de46-4a38-8b23-68a6e01ae60c	t
3ffdd8f4-0ad4-43c6-948b-b4406b3ac312	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALAR	EQUITY	USD	09aff85f-e9eb-4e77-93af-30e154213776	t
8c1ae6cb-a19c-4aa7-9e5c-044c0069cc69	78229f55-a5e7-4d56-80ad-b42a2d22304d	ALB	EQUITY	USD	8a0a5f0a-5272-40ea-8e49-b2baf354d9e5	t
c90f43d2-3ef7-4b04-86bb-286f067764be	128f07df-b765-42cb-9420-3ffc8145ecc9	ALCO	EQUITY	USD	8c752441-7ed0-4f66-98ed-d6f899720f49	t
cb70c921-4398-491f-bb0a-f1393e3849b1	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALDX	EQUITY	USD	72e7e233-d7d0-431d-b5cf-1bde08fd97d1	t
9380d840-cfa6-4f75-864d-45803c7188f6	128f07df-b765-42cb-9420-3ffc8145ecc9	ALEC	EQUITY	USD	67fee020-5cb9-4d61-b02b-a0a759eddbf6	t
36a695bc-f6df-47c5-ba87-0b1844380600	d0e72bda-a80b-4248-8822-8282d3b87d08	ALF	EQUITY	USD	4ff3bd7a-a8e7-4640-9573-314086f867ae	t
cb1fc5e2-af48-4452-a7bf-cff86d00164d	128f07df-b765-42cb-9420-3ffc8145ecc9	ALGM	EQUITY	USD	9933305a-ec99-4f68-9e23-68c4c5ba95c0	t
bd85a094-f7a4-4b70-b72c-d1846e20dbfb	128f07df-b765-42cb-9420-3ffc8145ecc9	ALGN	EQUITY	USD	7e3b2fd1-cb99-4ba3-9dd2-92062c5cd451	t
9dd3f77f-b848-4c00-b793-fa1ae08dfdd8	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALGS	EQUITY	USD	bd6110f2-a84a-447a-8090-77226e189d49	t
168f118b-64f6-47e0-ae96-c91e0689ad92	128f07df-b765-42cb-9420-3ffc8145ecc9	ALGT	EQUITY	USD	ca29d1dd-d6f0-49fb-b2f2-16f8f190640c	t
238da5a3-ed06-49d4-9c19-70b607a7fe81	128f07df-b765-42cb-9420-3ffc8145ecc9	ALHC	EQUITY	USD	efeb8f91-1351-4cea-92d1-21f4b98ac696	t
ed846b82-f356-4fcb-be33-9bdf94e8552c	d0e72bda-a80b-4248-8822-8282d3b87d08	ALIS	EQUITY	USD	df52078b-683f-436a-b294-f6b4361c9ffa	t
f3424540-5bfe-46b7-8e0a-e167e8d3b329	128f07df-b765-42cb-9420-3ffc8145ecc9	ALKS	EQUITY	USD	86228813-585d-4afc-98c0-34f79d793558	t
e6ea68a0-cc0c-4121-9eee-1dce1329b016	128f07df-b765-42cb-9420-3ffc8145ecc9	ALKT	EQUITY	USD	a2e995ca-ea28-4811-aab8-6520cea90f1d	t
940adcd4-cedb-4fb6-922c-ee62af88421e	78229f55-a5e7-4d56-80ad-b42a2d22304d	ALL	EQUITY	USD	59f59a8a-0220-40ae-8b9f-5148bf7c3844	t
522b82ea-2dc5-468d-8a64-ffa440c87ff3	78229f55-a5e7-4d56-80ad-b42a2d22304d	ALLE	EQUITY	USD	fe959111-30fd-4133-b247-9a4557f5cfd7	t
e6bff71d-5531-4a9c-b6c3-6fbb8232f197	128f07df-b765-42cb-9420-3ffc8145ecc9	ALLO	EQUITY	USD	3ba4a2a2-4801-4f8f-b5f6-308bdef799e6	t
3c09ba2c-2126-43d4-9799-c590c49e4142	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALLR	EQUITY	USD	978f9134-2317-4fd0-b0cc-0b45bd5bae4d	t
b4c1200f-60fb-4ad2-a9f0-2109976b2b3e	128f07df-b765-42cb-9420-3ffc8145ecc9	ALLT	EQUITY	USD	2d791362-3f1b-4805-b4e4-bf9322a8e01b	t
78e90a82-c6ea-4994-a684-713e54a4d7c3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALM	EQUITY	USD	8988b5de-fd2f-4e26-84e0-dd4193c02f57	t
dacbc173-9949-43bc-a1c4-e6c47d700cdb	128f07df-b765-42cb-9420-3ffc8145ecc9	ALMR	EQUITY	USD	63bc857c-4642-49ab-9b5f-01200c0bf8b9	t
0fc34ba4-d21d-4aad-a395-becefffb0148	128f07df-b765-42cb-9420-3ffc8145ecc9	ALMS	EQUITY	USD	0d5c2c4b-0743-424c-9f85-5b183039f7ce	t
c202e6d9-e8d1-428f-b6b7-b320f13f7ae2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALMU	EQUITY	USD	910f86fd-357d-40ab-aaea-2024b6cba4f6	t
65c68d5e-07cb-4d8e-89b0-c3f302dcccfd	d0e72bda-a80b-4248-8822-8282d3b87d08	ALNT	EQUITY	USD	76236463-9921-41de-a25e-ed0ec12b7e56	t
a238afb6-8d24-4483-b6b3-2444c3a784e1	128f07df-b765-42cb-9420-3ffc8145ecc9	ALNY	EQUITY	USD	1157f38a-f36b-42a7-9cf4-cd1a52fb8a02	t
8cbdbf2b-da33-402f-8d25-5c32c4d65f88	d0e72bda-a80b-4248-8822-8282d3b87d08	ALOV	EQUITY	USD	8f75c9b5-dd9a-4f4b-beed-71629d2133b0	t
174fb0e0-cff8-4754-a00e-ae97d92dcf7e	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALOY	EQUITY	USD	3e07880d-8af3-4fab-aebf-43e88fe183d5	t
2ec4d549-f3ac-4199-aff9-400f853d40f4	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALP	EQUITY	USD	d9d65888-0383-452d-bfec-c726d3cd6804	t
ff81e2cc-d106-40a7-9e25-6249e0bf2a66	d0e72bda-a80b-4248-8822-8282d3b87d08	ALPS	EQUITY	USD	e9ef477b-8af5-44bf-928b-7bfed6406e10	t
208d8233-88a2-4f8a-aa4c-51cb239bdc9d	d0e72bda-a80b-4248-8822-8282d3b87d08	ALPX	EQUITY	USD	cd105a0a-6378-4ea9-9ce8-fcd9624c3305	t
098b3c81-f331-492c-bc4e-de2b0a93fa2f	128f07df-b765-42cb-9420-3ffc8145ecc9	ALRM	EQUITY	USD	83a33e02-a268-458d-9f2c-f31f684b5d0a	t
5f297b86-ff4c-403d-a3fe-b1a9c3d9cedb	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALRS	EQUITY	USD	08ab087f-1417-414f-a69a-a90635beacea	t
ef54ad79-f8ac-48e7-b3fd-2c54568c5a54	a6ad5c71-c962-4662-9a77-f56585b60e82	ALSAF	EQUITY	USD	0aec1994-0ea4-4b60-a0fa-8ccf548526c4	t
28e39106-3d38-4b05-b8b1-ef74a311080a	d0e72bda-a80b-4248-8822-8282d3b87d08	ALT	EQUITY	USD	c19ac4a1-86fe-4a04-a9d8-7d5798abbd80	t
b34b654c-f562-49dd-83bf-b56fcf03f807	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALTI	EQUITY	USD	0828632c-5df4-46f1-8402-4a0f03d3b2c2	t
c2a3f2a4-51ca-4dbc-b97d-99bbdb9a1532	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALTO	EQUITY	USD	0634254f-754b-4f42-8302-aec7d52e4afa	t
cbc80c2a-d12a-443a-81cd-ad33cd1c7a34	d0e72bda-a80b-4248-8822-8282d3b87d08	ALVO	EQUITY	USD	175f6969-8381-43b8-9a1c-11c42ba1aae1	t
b7dfb351-52ea-4cae-8420-61cdce5db298	128f07df-b765-42cb-9420-3ffc8145ecc9	ALXO	EQUITY	USD	b8c1f6cc-0ca8-4662-a79c-3e317cb9de46	t
38829dd3-da10-4d5f-a62a-22a7917f0401	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ALZN	EQUITY	USD	761d7699-ce4b-41fd-8d60-b0e1f23825b8	t
f6e7c896-454d-41ff-809f-c8dcb75bee09	78229f55-a5e7-4d56-80ad-b42a2d22304d	AM	EQUITY	USD	fba01ac8-6fc0-4b79-9c78-c729e939663a	t
153d0ee8-58d3-40c8-acb5-3ec8283acfc1	d0e72bda-a80b-4248-8822-8282d3b87d08	AMAC	EQUITY	USD	988788bc-2e76-4dfb-be90-6d4b1b4feab2	t
3e7e6a03-2893-406a-9e60-d4bebae54967	d0e72bda-a80b-4248-8822-8282d3b87d08	AMAL	EQUITY	USD	43ac8327-667a-46ec-8cd0-437208b30bf9	t
990ab8cd-fefa-4c9e-b5b5-04e7f915be02	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMAN	EQUITY	USD	c6bddec5-bf4a-4b1c-b33d-ca7fbcdb6eaf	t
4b0124cb-857a-4324-84f4-3609a8e972e6	128f07df-b765-42cb-9420-3ffc8145ecc9	AMAT	EQUITY	USD	0171dc66-a4d8-4b97-b718-b661a9c3e4a9	t
4290f2b6-0feb-4ded-806b-f0cf49b3a51e	128f07df-b765-42cb-9420-3ffc8145ecc9	AMBA	EQUITY	USD	3b1e3d7d-dd42-4359-b708-0b288c16f6f1	t
58453690-0cae-495d-a652-3c316fb29b47	258bd190-fdf8-4958-8fab-fe6ca772615b	AMBFF	EQUITY	USD	99bb8a8e-e0a7-481f-b1f0-b93a0d36f8b9	t
6939c9d0-a9d9-4714-93c0-a5180b6ca0bc	d0e72bda-a80b-4248-8822-8282d3b87d08	AMBR	EQUITY	USD	02419afb-88f8-4c1c-b337-d0f21c170143	t
6c6e8ff1-7c83-495b-bb42-4bb2536369c0	258bd190-fdf8-4958-8fab-fe6ca772615b	AMCCF	EQUITY	USD	90b25392-2178-46da-88bd-a42ccf2f5842	t
60ce8d5f-3373-4122-b6d0-26286cb4a5f0	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMCI	EQUITY	USD	99a0c64b-cac0-4d37-bfee-c909aab46751	t
926e0359-70cf-41c4-958b-1239e0fccefb	78229f55-a5e7-4d56-80ad-b42a2d22304d	AMCR	EQUITY	USD	90b25392-2178-46da-88bd-a42ccf2f5842	t
763ac26b-87a5-45ea-aec2-c8d97639f0e9	128f07df-b765-42cb-9420-3ffc8145ecc9	AMCX	EQUITY	USD	54065eb7-d866-40c9-b5fa-f0a43c906474	t
1321181e-37b6-4d1b-919d-6cbe64175083	78229f55-a5e7-4d56-80ad-b42a2d22304d	AME	EQUITY	USD	373aa058-4c83-478a-af7c-fed8b8347050	t
913a9394-87cc-4f9a-8c5b-2107a0832afd	258bd190-fdf8-4958-8fab-fe6ca772615b	AMIGF	EQUITY	USD	1e6a8dd0-ba41-4fdb-ac8e-b106d086fcc3	t
54ac5055-e19b-41d3-8eef-f28ed6d35dc8	258bd190-fdf8-4958-8fab-fe6ca772615b	AMIH	EQUITY	USD	1ac36bcf-0e39-4207-9f14-466a4f9b22b3	t
85ada96d-87b1-4e7a-a333-7ef102063279	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMIX	EQUITY	USD	81e1b6a9-146d-4101-8976-56172bedbbe4	t
e7d5b4a8-23d0-4425-be22-960a5fcf3909	128f07df-b765-42cb-9420-3ffc8145ecc9	AMKR	EQUITY	USD	960e08e2-7988-4a46-aaac-79c36d96910b	t
b89a3d48-6d8d-4912-8cfb-fc904c4c848e	128f07df-b765-42cb-9420-3ffc8145ecc9	AMLX	EQUITY	USD	c6068259-643d-4156-8df3-69a44bc1fa59	t
c4676211-e46f-484f-9c02-853d5f7cdebf	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMOD	EQUITY	USD	21088d17-58a9-4118-ac76-ad950f796c4c	t
8491347e-3629-4464-9788-3ea78c4e2118	78229f55-a5e7-4d56-80ad-b42a2d22304d	AMP	EQUITY	USD	af15786f-77ee-420a-9942-8809eb57381e	t
ec0c4902-d3df-4188-8d31-0863641afc87	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMPG	EQUITY	USD	e74fe407-3aaa-480e-b692-465a574dfb2b	t
5d5bff8b-d321-4bf1-bd1f-e21f53ea711f	128f07df-b765-42cb-9420-3ffc8145ecc9	AMPH	EQUITY	USD	862c3a72-dde3-4032-a2c8-e1042469c1f4	t
ac7e9b76-acf3-488d-8730-0f32dce92081	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMPL	EQUITY	USD	a153cdc7-ce5c-4f3f-8d9d-092ef436d98f	t
feb13c2a-d5c2-4367-97f1-26c133e458cd	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMRN	EQUITY	USD	f7fa5207-bdfa-4402-b46f-8f69190fa448	t
8e29c950-5352-4cdc-8ac3-0d3ba86c8577	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMRO	EQUITY	USD	5d94221b-5178-4ded-a19e-3f776446a418	t
5186544a-4353-4ae0-a951-508173e70dc3	128f07df-b765-42cb-9420-3ffc8145ecc9	AMRX	EQUITY	USD	0d72513c-3a96-4b5d-984d-51b7ca84f899	t
670ee406-7bee-408c-b08f-75d6f7be9a5d	128f07df-b765-42cb-9420-3ffc8145ecc9	AMSC	EQUITY	USD	8b3c74c8-4b9e-4056-ba1f-03bef1d29940	t
80ad7afe-41db-4768-af48-060cec8960cd	128f07df-b765-42cb-9420-3ffc8145ecc9	AMSF	EQUITY	USD	d56d2dac-d004-442a-a220-94335e98f9dc	t
84080659-76c8-4321-845e-a3b068b3f91e	d0e72bda-a80b-4248-8822-8282d3b87d08	AMSS	EQUITY	USD	231ddbc1-f513-4794-b7c3-a208c87ccbae	t
3997c2d4-f648-4397-bce4-1253b11e91e7	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AMST	EQUITY	USD	ca90148a-80d9-4887-8fab-d456ebf0c6c5	t
2f4d5107-9fd0-43c0-a483-2173e37a6a59	78229f55-a5e7-4d56-80ad-b42a2d22304d	AMT	EQUITY	USD	855e431f-8294-483e-80b9-2536a5d2cddd	t
55232827-531e-4c62-9e68-8dfdd9174044	d0e72bda-a80b-4248-8822-8282d3b87d08	AMTX	EQUITY	USD	24d07980-ef09-4ba3-b2ec-a43460e9aa93	t
29b3cc40-df9b-4a76-a83d-39aa6adf6e7b	78229f55-a5e7-4d56-80ad-b42a2d22304d	AMX	EQUITY	USD	79c60f1e-9290-4676-8a76-2835ccfbf73e	t
df224b07-eaf4-48ec-a2b9-04393ce7654b	78229f55-a5e7-4d56-80ad-b42a2d22304d	AN	EQUITY	USD	c033cc3d-7026-41ff-822a-ec7d1e813240	t
76bceb60-b32e-469b-a480-0626dbe31f65	128f07df-b765-42cb-9420-3ffc8145ecc9	ANAB	EQUITY	USD	871347d6-903d-4183-8220-d410ab3b1e76	t
2d8107b7-579a-4ca4-8a29-eefcfaab1567	128f07df-b765-42cb-9420-3ffc8145ecc9	ANDE	EQUITY	USD	523688a2-c4f3-4d0e-8208-21823d5e99d6	t
77a2677d-4ba3-4ec8-9016-d25ea5d686fd	78229f55-a5e7-4d56-80ad-b42a2d22304d	ANET	EQUITY	USD	4a216dc1-0d84-4c36-b6bf-fa7f6ac8e61c	t
5e3645d8-ad3b-452e-b7cd-0200eaa6df99	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ANGH	EQUITY	USD	2970c9d0-9019-4c4a-8191-5f58e64fdb34	t
7d4b6fcc-2148-4695-bbdc-fc2aa4fd21d7	128f07df-b765-42cb-9420-3ffc8145ecc9	ANGI	EQUITY	USD	5d1492a6-e6c8-4c8e-8860-4a06186105ae	t
e6bf1d3c-2e27-49f4-9c82-6cc6b7d7cc97	128f07df-b765-42cb-9420-3ffc8145ecc9	ANGO	EQUITY	USD	269ab48e-6dc1-4280-9edd-e7f724183466	t
c652172a-aaa8-4ae2-a41d-e12a96a7c2c9	128f07df-b765-42cb-9420-3ffc8145ecc9	ANIK	EQUITY	USD	5a029720-8d1f-4e08-a7a3-b0e19efe0744	t
7898b882-b180-4077-8b84-7d804408e687	d0e72bda-a80b-4248-8822-8282d3b87d08	ANIP	EQUITY	USD	2c7c6e11-99df-41b5-a79e-110814d7a4c2	t
bd10d40b-a97b-44f3-b831-0baec4c3f075	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ANIX	EQUITY	USD	c76c73f7-4032-4d15-b75a-dd776232379a	t
d1d9663a-d711-47e9-9e9c-f1012a34a63b	d0e72bda-a80b-4248-8822-8282d3b87d08	ANL	EQUITY	USD	a3842ded-fab3-40cb-945d-157f3d612d34	t
25cde63e-5bdf-409a-a5a7-ccc953606f4d	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ANNA	EQUITY	USD	a9ccb65b-157d-4b61-85ae-35464599e494	t
2053ea3f-c4b1-45a0-a978-3a6798ef0aa1	128f07df-b765-42cb-9420-3ffc8145ecc9	ANNX	EQUITY	USD	3744dd8c-6038-495e-9232-ba9738afc19f	t
68fd8a3c-2590-49f1-accc-c7109f989269	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ANPA	EQUITY	USD	fe850435-b614-4c31-9ae8-cd38a29d2b65	t
8b8a0da0-9e15-4bcd-984e-f30210c5846f	128f07df-b765-42cb-9420-3ffc8145ecc9	ANT	EQUITY	USD	3f0e6be1-88a3-499b-b316-fff21bebc228	t
b107daa4-52bf-4698-9cd3-57dc5024ecd1	d0e72bda-a80b-4248-8822-8282d3b87d08	ANTA	EQUITY	USD	5bec3e11-ceda-4a79-993c-b470316f755f	t
095d0358-f46f-4cb9-a187-892df936c509	128f07df-b765-42cb-9420-3ffc8145ecc9	ANTX	EQUITY	USD	4fd7bcdf-a581-453f-8414-76cdd68b1c5c	t
cd905be0-9fdb-40ab-97c2-b9d1477e4e9e	258bd190-fdf8-4958-8fab-fe6ca772615b	AOBI	EQUITY	USD	abf76196-3ed7-49ae-9bd0-592c84b5ce58	t
283d248a-7bbd-4c45-9d70-ec6182cb9c09	78229f55-a5e7-4d56-80ad-b42a2d22304d	AON	EQUITY	USD	751b2eb0-1773-40cc-a05a-5c69d7343f14	t
766d5068-1f26-4ed1-9ee8-17d26a321172	78229f55-a5e7-4d56-80ad-b42a2d22304d	AOS	EQUITY	USD	1dc57135-d93b-4ee3-8cba-aa7ce41b8cb6	t
1fd480b3-36c7-4912-bcb2-1fc7e01362b0	128f07df-b765-42cb-9420-3ffc8145ecc9	AOSL	EQUITY	USD	d25c583a-5ce6-4e5d-8813-f5ec3449f54c	t
2bf48323-d9eb-4b44-942b-38914a691008	128f07df-b765-42cb-9420-3ffc8145ecc9	AOUT	EQUITY	USD	d9b7a39e-1690-4774-b994-b7358ba98e3a	t
0c3bddda-f76a-4dea-a1dd-9ed44d2fd821	78229f55-a5e7-4d56-80ad-b42a2d22304d	AP	EQUITY	USD	84d50c44-053a-4b15-9173-454fad6ef1ef	t
2a5cd698-394f-4a6c-b335-8385933c72db	128f07df-b765-42cb-9420-3ffc8145ecc9	APA	EQUITY	USD	28c4b530-61d4-4396-9316-a8d3942bed11	t
4050eb93-c611-4080-8d08-cf701ed06fbb	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APAC	EQUITY	USD	4b4bdc53-3ff5-43cc-a705-918be2e60322	t
6c22a340-62c4-4ae9-98ba-772cfd6c3856	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APC	EQUITY	USD	85ce7fa1-b9da-4d0d-ac36-3c095cb5f865	t
bc733ab8-99b3-40fd-8471-f80b295bf099	78229f55-a5e7-4d56-80ad-b42a2d22304d	APD	EQUITY	USD	35a8d83e-806f-446d-ad61-e54a9a1c62e8	t
7f79f99e-2265-4fff-b14c-f5fd0bd7509b	128f07df-b765-42cb-9420-3ffc8145ecc9	APEI	EQUITY	USD	eb448b39-21dc-407c-89cb-74dc90c47715	t
55a0117a-6aca-42d3-84c9-1268fd807a2b	78229f55-a5e7-4d56-80ad-b42a2d22304d	APH	EQUITY	USD	2d4b638d-db98-4d12-bc18-727b16b86f4d	t
998e4c67-d2d7-4620-8edb-0a0d93234036	128f07df-b765-42cb-9420-3ffc8145ecc9	APLD	EQUITY	USD	46c9298e-37cb-463d-8618-c1046e956f25	t
3f7ae7dd-cc96-4121-915d-f4b119c47ef5	78229f55-a5e7-4d56-80ad-b42a2d22304d	APLE	EQUITY	USD	26183682-7ba4-4c55-903a-1fd7426b5d5b	t
65d97416-5a5a-4cec-b419-ed4039a57731	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APLM	EQUITY	USD	057d2149-5cba-4091-9e80-cc76d2baee43	t
fd441066-ca47-4a94-bf12-4b44e31847aa	d0e72bda-a80b-4248-8822-8282d3b87d08	APMC	EQUITY	USD	e2da35d0-515c-405c-b73a-1a43ec903457	t
29a964b0-b7b9-45c4-83dd-b8f83318e20f	d0e72bda-a80b-4248-8822-8282d3b87d08	APMCU	EQUITY	USD	e2da35d0-515c-405c-b73a-1a43ec903457	t
d01bef44-237d-4528-a6c3-ae74a3f5559c	128f07df-b765-42cb-9420-3ffc8145ecc9	APMD	EQUITY	USD	9a16e968-9945-4043-b0d1-684f5dcff4b6	t
d4716403-868c-405c-81e1-1cc11a05ac09	258bd190-fdf8-4958-8fab-fe6ca772615b	APMNF	EQUITY	USD	bc599dc8-a643-4b27-a0c4-57e2e6842e84	t
03a40255-6cfd-4bdc-9538-7a9252f091b4	78229f55-a5e7-4d56-80ad-b42a2d22304d	APO	EQUITY	USD	4311d45e-32cc-4c76-81a4-e1d705bc8872	t
0b893322-f047-44e9-aa74-22ab223b7b40	128f07df-b765-42cb-9420-3ffc8145ecc9	APOG	EQUITY	USD	9a801842-8e6f-43c8-aba8-b8af9e3236bf	t
4f426027-c0fe-4f24-ade0-d62a1d0e437b	128f07df-b765-42cb-9420-3ffc8145ecc9	APP	EQUITY	USD	6f627ce4-85b7-4806-99f7-fead821a18da	t
49a17119-38e4-450b-9550-13f6ef3cab66	d0e72bda-a80b-4248-8822-8282d3b87d08	APPF	EQUITY	USD	8dec462f-b955-4598-86a2-bc07043fd061	t
b7b06b3a-45c1-4268-8763-14433577822e	d0e72bda-a80b-4248-8822-8282d3b87d08	APPN	EQUITY	USD	be00a6e1-150e-4cd6-9f7a-4f051f16cfd6	t
a38a7b41-a38e-499b-a1c0-3d20efcb6fb5	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APPS	EQUITY	USD	147158b0-da27-4044-a23e-27fc1d711fa8	t
79535670-acd3-4ca7-9404-b4c7ad7d65b9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APRE	EQUITY	USD	4c96a5ca-cbbf-416f-af46-c3890b9dd462	t
6f045a1b-a55b-46e4-946e-127f975d4088	78229f55-a5e7-4d56-80ad-b42a2d22304d	APTV	EQUITY	USD	2a3b0b80-03b0-45bd-8125-9b52701822b5	t
dee513e4-b272-4228-b46b-2775c8cb2a95	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APUR	EQUITY	USD	ee5a50f5-c5c1-4e4c-bfe0-3d8a54078a69	t
3ed5e612-c325-428f-991c-a83d7ec309e3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APVO	EQUITY	USD	2e783a97-92f3-4897-8e4b-271953e77229	t
2c84db73-415b-4322-9084-b9eb1202bd74	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APWC	EQUITY	USD	75109127-c59f-4ac0-8ce1-92d36522fde3	t
cc641410-c8b9-4e64-aaa9-a6b7cd2f2551	2d45ddda-336b-420b-9e1b-3f16fcd571f8	APXC	EQUITY	USD	1d4655ba-5ff1-4e00-ad6f-e3773065401b	t
3e739a8c-8340-4de1-b121-e8c4cb305b0f	d0e72bda-a80b-4248-8822-8282d3b87d08	APXT	EQUITY	USD	c6061838-bcdb-44ca-8f78-738cf69e5ac8	t
466ff056-0896-42dd-a09e-ad7d39b9e8bf	128f07df-b765-42cb-9420-3ffc8145ecc9	APYX	EQUITY	USD	0e3803c4-dc06-4e34-b835-55fd7a404da6	t
fa7f49b4-ae5f-40a0-a3e7-117531e0d982	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AQB	EQUITY	USD	97ef2d5d-8b48-48f8-8078-799a1cf037a8	t
3c244100-ac88-4429-a323-b17d7eef4f34	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AQMS	EQUITY	USD	8cedf2ce-4277-464b-bbab-10e059a8aa2e	t
5afdaeeb-7133-4234-a15b-c209855d1a08	d0e72bda-a80b-4248-8822-8282d3b87d08	AQST	EQUITY	USD	0fe6a2d9-1d52-4425-8c2d-abb300f10a6f	t
8219ad0d-094b-4cad-b8ac-68274dc3fd8d	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARAI	EQUITY	USD	f22878d4-1691-4899-ab00-dd785d3a6de0	t
29a658a5-bd46-4336-9752-cb84627af82f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARAY	EQUITY	USD	9d4af3c4-683a-4275-9e1d-175a1844b1c0	t
ac2f690b-4cff-4655-a0da-1025922ffaf1	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARBB	EQUITY	USD	8e1cbc51-5cc4-4d41-a55a-0ca8c3b347d6	t
672be353-fc27-423f-baf5-eb9b3f1ec920	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARBE	EQUITY	USD	303a089d-a516-4a7f-985e-9f65b077ee83	t
4590b62b-4a62-4d95-a8d5-9eab44138c8b	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARBK	EQUITY	USD	e4c9bc87-e0a2-4ce4-9deb-bae6bd4b6c70	t
24ba641e-750f-4393-b07e-e7c6a0621c99	128f07df-b765-42cb-9420-3ffc8145ecc9	ARCB	EQUITY	USD	97b29ff2-c1ee-4728-9152-061bc24f6ced	t
780db031-10ca-4ca1-8beb-38e7cc0a5c9a	d0e72bda-a80b-4248-8822-8282d3b87d08	ARCI	EQUITY	USD	20328a21-7826-45d2-b1a0-0cc5b3b5bfc7	t
8c43e638-f983-44cf-90ae-f2d9f1bc3ffd	d0e72bda-a80b-4248-8822-8282d3b87d08	ARCL	EQUITY	USD	2494aad4-c7a6-465e-9b91-fbb8f63b8ba8	t
26112fb0-3458-4c7c-8fe5-85a764f0483e	d0e72bda-a80b-4248-8822-8282d3b87d08	ARCT	EQUITY	USD	b33eff83-44b6-4fdd-854f-d9117ca6ed40	t
67ba94d6-9a8a-4446-a217-d8191a7fd3c9	d0e72bda-a80b-4248-8822-8282d3b87d08	ARDX	EQUITY	USD	e7e7cff3-6177-41fc-a646-0cb3b21cfb58	t
7f5915a5-9a9c-42d9-b527-8ce932bbb56a	78229f55-a5e7-4d56-80ad-b42a2d22304d	ARE	EQUITY	USD	b6d4d268-3b66-4e5e-bb7b-2963a7323cca	t
310d1378-e8b6-40d2-98b8-27daba6b0f70	2d45ddda-336b-420b-9e1b-3f16fcd571f8	AREC	EQUITY	USD	8d65c265-2b46-4ffb-b0e6-f0d203679d92	t
e9c61209-9939-4efe-bc65-30465f1ec801	78229f55-a5e7-4d56-80ad-b42a2d22304d	ARES	EQUITY	USD	51991e7d-be85-4f32-b26c-004ed4fbe4de	t
7854b1df-3f64-4c39-8c7f-b0e9cbc1755d	128f07df-b765-42cb-9420-3ffc8145ecc9	ARGX	EQUITY	USD	aff6cec1-f2db-4eed-88e5-e4aed6cb8948	t
b049ca93-5055-4e6e-a97e-738e306cd91d	128f07df-b765-42cb-9420-3ffc8145ecc9	ARHS	EQUITY	USD	13d84d49-9459-450c-b6ba-9cca625fcfa9	t
ea657eda-c12c-4f1b-ba0a-f70bf409db0c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARKO	EQUITY	USD	479995d9-b6dc-4c53-8d52-ba7c73c19e1a	t
86a36203-fa8a-4c94-af82-7d6acec834cc	d0e72bda-a80b-4248-8822-8282d3b87d08	ARKR	EQUITY	USD	ae7c49e5-e44b-4ac9-b2bd-dee7aae147e7	t
82a3dc6a-d14b-4a66-8cc5-bec9544e50e7	128f07df-b765-42cb-9420-3ffc8145ecc9	ARM	EQUITY	USD	a328982f-d034-46a1-928f-2e8b236536d5	t
637e61ed-a176-43e4-bed8-7597c2b3c9a9	128f07df-b765-42cb-9420-3ffc8145ecc9	AROW	EQUITY	USD	5b491f93-3c24-47b9-957f-4008e2083d83	t
16dcaabf-eafb-45e3-a953-d7acae6ac5dc	d0e72bda-a80b-4248-8822-8282d3b87d08	ARQ	EQUITY	USD	0b5aa1fc-c5ce-4721-ab28-a42ec4d32143	t
7a3e8711-d592-4cc8-ba4e-fb8072c4cf59	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARQQ	EQUITY	USD	2c1afb45-0894-4174-bfbb-9551774d651f	t
42079842-b02d-4725-8d7b-ecb1cce6d446	128f07df-b765-42cb-9420-3ffc8145ecc9	ARQT	EQUITY	USD	0fb37a0a-90eb-4512-947f-d2918794d7b9	t
b620ca69-adaa-4855-981c-ef56e837cdfc	78229f55-a5e7-4d56-80ad-b42a2d22304d	ARR	EQUITY	USD	49775e9e-1773-4df1-a791-dde082d9414b	t
e80ff9ea-b95f-4641-91bd-5f247753a00b	d0e72bda-a80b-4248-8822-8282d3b87d08	ARRY	EQUITY	USD	1ff5811d-80ae-4d56-8a8f-b7eacdeab073	t
57795eb0-2bf1-4c5a-9b90-7f715e408727	d0e72bda-a80b-4248-8822-8282d3b87d08	ARTC	EQUITY	USD	566acef1-5db4-4c4c-aa58-a88c11a5e51e	t
e5dc11bc-77a0-482e-94bc-55dab36a1da0	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ARTL	EQUITY	USD	e8b0aa69-047f-475d-b34d-6ad49a695b6d	t
af5214a6-2d8c-47ff-8a04-bed81bbe0cdf	78229f55-a5e7-4d56-80ad-b42a2d22304d	ASB	EQUITY	USD	aa320f1d-00a3-4067-ae8e-1dcb32582e8a	t
38707263-5897-4e3e-94a3-9feaba3894a7	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	ASNS	EQUITY	USD	39b2a944-bbd4-419a-b54b-1b465308b3e1	t
7b6a1728-0bd1-4879-81e6-9c8b7cb88b9e	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ATEX	EQUITY	USD	903995b9-fbc9-4ffd-8ac7-f169d40e584d	t
2e2db4d0-8f82-4fa9-8d72-baf2fd6a9ae4	a6ad5c71-c962-4662-9a77-f56585b60e82	ATGAF	EQUITY	USD	d6292f48-a5b6-473c-a0c7-d19a8905e62f	t
12e2e643-dcc7-4ca7-a2ee-cba8f089426a	78229f55-a5e7-4d56-80ad-b42a2d22304d	ATO	EQUITY	USD	b5a55ec6-e790-4635-8334-b88a606e990c	t
a6ede40c-fb2c-45f2-b142-60ca1ed78824	258bd190-fdf8-4958-8fab-fe6ca772615b	ATTOF	EQUITY	USD	da4b2453-e090-435d-81e3-7b04476a55ff	t
9496c303-7232-485b-a652-a940acab887e	db939731-a169-4b75-b7e3-c5f65b75881a	ATUSF	EQUITY	USD	e1437799-3856-42fd-9c4c-4ab38a0d5bf8	t
0e37ad8c-222e-466a-99a4-b37937942fba	128f07df-b765-42cb-9420-3ffc8145ecc9	AUGO	EQUITY	USD	b148bfcd-6041-45f3-a139-18c89768c67c	t
3c6f3777-dbb7-43f1-9604-0bc428c52df5	258bd190-fdf8-4958-8fab-fe6ca772615b	AURT	EQUITY	USD	1f5039e8-69b9-4758-a88b-baacb9de086d	t
28756649-58e0-43a5-8285-29931af5a6d9	78229f55-a5e7-4d56-80ad-b42a2d22304d	AVB	EQUITY	USD	19fac1b6-f4a4-4792-8327-b368e96cffd5	t
3f6d7eed-4936-4dd8-85a4-ef70d8f78405	258bd190-fdf8-4958-8fab-fe6ca772615b	AVHNF	EQUITY	USD	3b47f527-e5fb-414c-813d-cc3476fdc966	t
82030d82-bfed-4c22-87db-e631687f54dd	d0e72bda-a80b-4248-8822-8282d3b87d08	AVR	EQUITY	USD	d2fcb8b6-e38a-40dd-8e32-9d7fae64dabc	t
0d0c36cd-343c-4411-b98b-ae28dad38f88	78229f55-a5e7-4d56-80ad-b42a2d22304d	AVY	EQUITY	USD	b48f87c3-ba82-4a20-8a10-4a4f4af80495	t
69369442-33ba-4cec-b416-62cdb3f2382a	78229f55-a5e7-4d56-80ad-b42a2d22304d	AWF	EQUITY	USD	a9ae44ef-ffa3-47f7-a4f4-2d5313b6b272	t
ce4d27d8-5d3b-41ec-8f02-c8de3d941f5d	d0e72bda-a80b-4248-8822-8282d3b87d08	AWINW	EQUITY	USD	8a9860b0-0c5c-47ef-bff1-b23e6a6d7527	t
376bf552-c355-4bf6-ad91-6ca8772b6ded	78229f55-a5e7-4d56-80ad-b42a2d22304d	AWK	EQUITY	USD	24b1e552-edce-4fd8-baae-db9be1224234	t
e384b601-809e-4ef9-8546-9bd4d81bd0de	128f07df-b765-42cb-9420-3ffc8145ecc9	AXON	EQUITY	USD	aa6b4fe9-530f-47f9-a8f8-b1fa58c1c4be	t
fc6b5a3d-97f8-4119-9f8b-5461c1542ebf	78229f55-a5e7-4d56-80ad-b42a2d22304d	AXP	EQUITY	USD	3e6b0877-5959-400f-9db4-c25af1bcc74d	t
e0e189fa-65c1-4af7-ae6a-fc6208621d16	128f07df-b765-42cb-9420-3ffc8145ecc9	AYA	EQUITY	USD	bf0ae14a-1470-4ead-9759-e0da18b086c1	t
660c42d2-c4e9-4f44-a82e-4cdf6fe18231	78229f55-a5e7-4d56-80ad-b42a2d22304d	AZN	EQUITY	USD	16543ead-ab25-422d-930c-75df43a14ef0	t
b694439c-afcd-4806-96e2-9a4cc7f2b517	78229f55-a5e7-4d56-80ad-b42a2d22304d	AZO	EQUITY	USD	d04b2ae7-9f36-428d-baa4-9d675b504989	t
1dce11f5-b6ff-424a-9ced-d0f11f9000fe	78229f55-a5e7-4d56-80ad-b42a2d22304d	B	EQUITY	USD	b0b14fbe-cb5d-4dd2-9c9a-974f3a08c781	t
88d39da9-0114-4739-9ec7-79b6d5f41ae4	78229f55-a5e7-4d56-80ad-b42a2d22304d	BA	EQUITY	USD	6910c369-642d-4269-b79a-d92e32d428be	t
b9f8e305-15b8-4674-b415-6d0951e93e53	78229f55-a5e7-4d56-80ad-b42a2d22304d	BABA	EQUITY	USD	55a911f6-64da-4ed2-aa19-93936c6ae4a7	t
13c36f89-4f82-48d8-9798-fdc27802c7f9	78229f55-a5e7-4d56-80ad-b42a2d22304d	BAC	EQUITY	USD	f924b39a-0285-4c58-a44e-c6614591f823	t
fcfb095b-a80d-42cb-a36e-ab9e2608201b	d0e72bda-a80b-4248-8822-8282d3b87d08	BACC	EQUITY	USD	ffc803d1-1095-4cda-8741-bf49988d0b48	t
4e0599b3-0610-4562-bbd5-0b79a6a61e78	78229f55-a5e7-4d56-80ad-b42a2d22304d	BALL	EQUITY	USD	bb630d39-ba47-44ca-b957-4e6f7b3fb9ad	t
258ef8a9-b768-4ccc-8e99-e9e933b8e171	78229f55-a5e7-4d56-80ad-b42a2d22304d	BAX	EQUITY	USD	f5907130-9903-436e-8990-030df468dcd2	t
e9a24674-8227-4f32-bb7e-3c6c76e75b97	2d45ddda-336b-420b-9e1b-3f16fcd571f8	BBGI	EQUITY	USD	e23a0139-4e34-4150-8004-e82a22d3e61e	t
b53147a5-a1c2-42af-92bb-8853b8573a5e	d0e72bda-a80b-4248-8822-8282d3b87d08	BBNX	EQUITY	USD	7c9b6d69-7551-4688-943f-cf94b7c26c11	t
fa31bfac-ad65-4d1d-82cf-775a34a1d7cb	78229f55-a5e7-4d56-80ad-b42a2d22304d	BBY	EQUITY	USD	53abf96c-af06-470f-9c7a-90d31dad0827	t
78e3bf60-6f32-40f5-b814-3c46565179ad	258bd190-fdf8-4958-8fab-fe6ca772615b	BCEFF	EQUITY	USD	51b1651e-a152-44c4-8476-c32d868ce5c5	t
dd4005a9-a6c8-49f0-8d4f-8de7daf2366c	258bd190-fdf8-4958-8fab-fe6ca772615b	BCEXF	EQUITY	USD	51b1651e-a152-44c4-8476-c32d868ce5c5	t
15662e19-2170-43d9-9870-dba948b3dd1d	78229f55-a5e7-4d56-80ad-b42a2d22304d	BCO	EQUITY	USD	25dbfad3-7584-474c-b340-06e6a6bd591a	t
a6088c89-19ac-429f-83df-7c9c929c466a	78229f55-a5e7-4d56-80ad-b42a2d22304d	BDX	EQUITY	USD	af253c86-3f19-4dc7-8710-e548a869fcd2	t
30998ee8-090b-4e16-a30c-ed477f800412	78229f55-a5e7-4d56-80ad-b42a2d22304d	BE	EQUITY	USD	b18ca688-185b-4238-8591-48540f0decfb	t
c4793ead-afd3-4de0-937a-4a45031b81d9	d0e72bda-a80b-4248-8822-8282d3b87d08	BEAG	EQUITY	USD	f377070e-985b-414c-bd25-348c80439143	t
cb3bdf0b-a51d-433c-a385-46aedfca23e9	128f07df-b765-42cb-9420-3ffc8145ecc9	BEAM	EQUITY	USD	47b6ec4a-c553-4f38-bc1d-63029e9533aa	t
8bac57c7-12a7-46e1-93ad-870836bb717e	2d45ddda-336b-420b-9e1b-3f16fcd571f8	BEAT	EQUITY	USD	4cdb0fbc-3dd0-4d69-b9ee-bbaca47edcd3	t
a2e498c3-9c0e-4c44-953b-a073da317fce	258bd190-fdf8-4958-8fab-fe6ca772615b	BECEF	EQUITY	USD	51b1651e-a152-44c4-8476-c32d868ce5c5	t
f93262b5-3549-44d2-9256-391ce29ca587	78229f55-a5e7-4d56-80ad-b42a2d22304d	BEN	EQUITY	USD	363605d1-7534-4443-bb30-c26d5a18d9d5	t
701642e8-5949-46e8-9685-077d68f96e94	78229f55-a5e7-4d56-80ad-b42a2d22304d	BEPI	EQUITY	USD	38d805d0-f3d0-4a9a-bd3d-45ca1a4993b8	t
0751415b-7a73-4c98-850f-6000979e7f23	78229f55-a5e7-4d56-80ad-b42a2d22304d	BF.B	EQUITY	USD	64da5def-de51-458a-af24-e98c575b4a45	t
5af5dfc2-7402-4f84-8895-53e3dfb5fb8a	78229f55-a5e7-4d56-80ad-b42a2d22304d	BFH	EQUITY	USD	665571ea-c4b1-4d60-b8e3-a88a608bd069	t
7e243084-0f71-4d80-9056-8cfa87aa47ba	2d45ddda-336b-420b-9e1b-3f16fcd571f8	BFLR	EQUITY	USD	1bb514cb-18cd-447a-ab80-58d4738919d6	t
e90939ea-f965-4750-8d3f-64bca4bdc1a8	78229f55-a5e7-4d56-80ad-b42a2d22304d	BG	EQUITY	USD	ac1a817a-ff90-4e0a-b2a7-423ebb4e0f44	t
9783b088-705c-44e8-abfd-5e59c26536dd	78229f55-a5e7-4d56-80ad-b42a2d22304d	BGB	EQUITY	USD	40e1913a-9619-4436-a2fd-26094bedbd85	t
9acd37ff-0ede-4b18-ac40-c9b143c67cd2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	BGLC	EQUITY	USD	0e13eeee-3ade-41ac-917a-c97ab101f33d	t
5dde6efe-f84b-4cb7-858e-11a96086c9d9	78229f55-a5e7-4d56-80ad-b42a2d22304d	BH	EQUITY	USD	750d1678-8c87-4d0d-a384-9a0395d67bf6	t
b93b0cd9-e725-44de-a065-8879e6d4bd5e	258bd190-fdf8-4958-8fab-fe6ca772615b	BHCCF	EQUITY	USD	44bbb220-b612-4c47-af71-2d53d253eabf	t
8d97096b-2df2-4c50-b310-4d227edbd167	128f07df-b765-42cb-9420-3ffc8145ecc9	BIIB	EQUITY	USD	56a4b963-594d-4c14-81a6-0204ca65bf45	t
b4e8d1d5-1208-4358-a459-3f7f7f14aa54	258bd190-fdf8-4958-8fab-fe6ca772615b	BIMI	EQUITY	USD	61fb1f67-4b5a-43d4-83fa-1faf0fadc926	t
0ed7b30c-9724-4f84-b61a-3573b89d0071	d0e72bda-a80b-4248-8822-8282d3b87d08	BIOT	EQUITY	USD	6ec609dc-6e56-4c22-a831-723fccd7c4e4	t
9516ff49-3b3e-47fe-b9b4-89b0a95cc10d	258bd190-fdf8-4958-8fab-fe6ca772615b	BIOYF	EQUITY	USD	78a5a7bb-dc7d-4ea3-a057-df79e0247c48	t
4352bf43-e640-442f-9c77-77553a567fa8	78229f55-a5e7-4d56-80ad-b42a2d22304d	BIT	EQUITY	USD	d0e465c2-e2ca-4029-a7bb-6f5ccff72415	t
d74721d0-4ad6-48e8-81dd-b563c3bdc500	d0e72bda-a80b-4248-8822-8282d3b87d08	BIXI	EQUITY	USD	7a768d1f-23d4-4d52-9dbc-23f5e6cb5e27	t
1d443825-d384-4203-a93d-6250c1193168	128f07df-b765-42cb-9420-3ffc8145ecc9	BKNG	EQUITY	USD	7320542b-de25-4d07-9986-6cea768a4de5	t
c918dd85-e8e2-486b-9caf-5b11498e5d64	128f07df-b765-42cb-9420-3ffc8145ecc9	BKR	EQUITY	USD	627682ec-8440-433c-9602-883963da1842	t
2c2be127-fdbd-4506-b6e7-fcc18aa63659	258bd190-fdf8-4958-8fab-fe6ca772615b	BKZHY	EQUITY	USD	dab05ea2-6b4b-44c0-a658-59cd4da894c1	t
b9a60bdb-c426-4f8a-a7f7-9654c1aab02c	128f07df-b765-42cb-9420-3ffc8145ecc9	BL	EQUITY	USD	1fe7ad17-35cc-4726-afed-4f6542dbd7a0	t
ca5602ca-c2bc-49a4-90c1-f9fb090d5235	78229f55-a5e7-4d56-80ad-b42a2d22304d	BLDR	EQUITY	USD	35d32244-25aa-45e7-a238-b83db48ec89e	t
0d001b6c-71a6-43ca-8ee8-a07d31936b53	258bd190-fdf8-4958-8fab-fe6ca772615b	BLGFF	EQUITY	USD	08626d6a-584f-437b-ae26-838370042393	t
0d3d041f-e2f6-4766-9a1a-a6c575ad1fb6	78229f55-a5e7-4d56-80ad-b42a2d22304d	BLK	EQUITY	USD	0f19426d-d5f4-4863-9531-f37855a0ffb3	t
7e3c6215-49ca-402a-bd74-a01a7989a063	128f07df-b765-42cb-9420-3ffc8145ecc9	BMRN	EQUITY	USD	f385f88f-f28e-4766-aa0b-74ea06831ecf	t
b05ce467-ef36-4f8e-bde3-107f6820cbf8	78229f55-a5e7-4d56-80ad-b42a2d22304d	BMY	EQUITY	USD	6c0ebc96-b51d-4dde-b207-6ee2768b8e93	t
d2c59f52-0104-4031-83af-cfccf1473ab2	258bd190-fdf8-4958-8fab-fe6ca772615b	BNHUF	EQUITY	USD	704bc0b0-c285-419f-9879-b57fd4121ceb	t
947aad58-2611-4bf3-a88a-57675c9de3ae	78229f55-a5e7-4d56-80ad-b42a2d22304d	BNY	EQUITY	USD	ae7ca19f-2415-4240-94cb-d43155cfe957	t
c4cf68b4-afa8-4404-87c9-191a8915b9e4	128f07df-b765-42cb-9420-3ffc8145ecc9	BOLD	EQUITY	USD	75e520b3-e7a9-40f1-b866-cd53f8996786	t
b3729ab4-146e-43e1-8052-8d84058a0aa0	128f07df-b765-42cb-9420-3ffc8145ecc9	BPRN	EQUITY	USD	d6180b6a-2e07-4594-90e7-edd41ff29637	t
6a6a991d-4b09-4e20-bf79-34b6f3cdfb3e	78229f55-a5e7-4d56-80ad-b42a2d22304d	BR	EQUITY	USD	c0c9423f-0dc2-4a5c-b50c-23b8d3df4b6e	t
6a571597-3c64-4c31-a9b7-19e5825a718f	258bd190-fdf8-4958-8fab-fe6ca772615b	BRAGF	EQUITY	USD	4defaa6a-3d8f-4cb0-addb-c9532bacffdf	t
f01691f7-8987-48c8-99c5-04a10d961529	258bd190-fdf8-4958-8fab-fe6ca772615b	BRAXF	EQUITY	USD	3365a27d-b8f1-4365-a0ec-d7226b08876d	t
a45e12a7-264a-4a51-a589-a72163ad943d	258bd190-fdf8-4958-8fab-fe6ca772615b	BRCTF	EQUITY	USD	4f081c0e-7eeb-4f23-ba83-3c215cdb2d5f	t
973f2425-4b50-4c02-98a0-fb711a59878c	258bd190-fdf8-4958-8fab-fe6ca772615b	BRIOF	EQUITY	USD	6fc7b7e2-986a-4f90-8cfa-52d848bb8246	t
28e8d6e1-4704-4770-b11f-843af7ecbe8b	78229f55-a5e7-4d56-80ad-b42a2d22304d	BRK-B	EQUITY	USD	88bd09aa-e7b2-4833-a8dd-70b2c9f57bc7	t
5bc4fdbd-63dc-4742-a48e-d5f2755bce59	78229f55-a5e7-4d56-80ad-b42a2d22304d	BRK.B	EQUITY	USD	88bd09aa-e7b2-4833-a8dd-70b2c9f57bc7	t
33db0cf8-867f-40bc-83ee-5125402778b6	78229f55-a5e7-4d56-80ad-b42a2d22304d	BRO	EQUITY	USD	6ff7e583-25a2-4fb1-afa4-d928f87e6eeb	t
a8450973-14cd-4a16-8ff5-ad4732dd428e	258bd190-fdf8-4958-8fab-fe6ca772615b	BROGF	EQUITY	USD	8845f159-f6ba-4680-88f0-74587c33a1f5	t
60e9cee0-c66a-4be0-8c33-0956a698c7f7	258bd190-fdf8-4958-8fab-fe6ca772615b	BRRLY	EQUITY	USD	293a0953-1f2f-438d-a3f9-22844f6ae133	t
f1c5bef4-e2e4-4e61-8c80-fada4c55f37c	258bd190-fdf8-4958-8fab-fe6ca772615b	BRTHY	EQUITY	USD	56506a55-d0c7-4b5f-ae2a-28a059383926	t
44b17705-3978-4164-8f61-0605b6aa6004	d0e72bda-a80b-4248-8822-8282d3b87d08	BRTMW	EQUITY	USD	17ff6a2e-80fd-4187-aa14-d41e0ac41a89	t
58da911e-2854-4dde-8671-28c4da401ad0	2d45ddda-336b-420b-9e1b-3f16fcd571f8	BSAA	EQUITY	USD	2c41170b-503d-4653-9497-f3a8cff2207c	t
a2c4f2af-0bdd-4f26-aa75-f69bb75c9bca	78229f55-a5e7-4d56-80ad-b42a2d22304d	BSX	EQUITY	USD	96be0d9f-6956-45a8-86d1-dc770c0bb11e	t
40db8608-1a47-4f4b-b911-e137f3b2864e	d0e72bda-a80b-4248-8822-8282d3b87d08	BTQ	EQUITY	USD	ee6e4aa8-5ddd-440c-aab4-197ba8a1c492	t
a0c0cce8-ef9c-4c76-99c8-b90f118ee660	258bd190-fdf8-4958-8fab-fe6ca772615b	BTSBF	EQUITY	USD	fa6246d5-3ef6-4047-89b0-41b041325ad5	t
19613347-ef0d-4117-8e63-ba05700d268b	128f07df-b765-42cb-9420-3ffc8145ecc9	BUC	EQUITY	USD	eccca067-e7e2-4d90-b858-21b711025724	t
927e354a-cac6-47cf-8b95-19661e9c43f3	db939731-a169-4b75-b7e3-c5f65b75881a	BUKS	EQUITY	USD	ba1091ee-db2f-4a1c-91f1-dfdaf0f5b532	t
fc2135a1-0b72-4f7b-b9af-f38f4ae981a8	db939731-a169-4b75-b7e3-c5f65b75881a	BVRXF	EQUITY	USD	50052aee-7d35-49a9-b673-f1952c4a38c0	t
4f661b35-0aab-4fcf-9896-0aae3ffebb4b	78229f55-a5e7-4d56-80ad-b42a2d22304d	BX	EQUITY	USD	470f607c-a664-429c-8c3a-fcfa06c32842	t
1de799ef-a1ec-4c7a-b7b3-de97141c2e90	78229f55-a5e7-4d56-80ad-b42a2d22304d	BXP	EQUITY	USD	802866fa-58da-47bd-a09b-d7153f82ab73	t
4dafc19c-757b-4b6c-9cd6-3603cd5a172d	258bd190-fdf8-4958-8fab-fe6ca772615b	BZLFY	EQUITY	USD	e49dcfa2-5b2f-4f92-bbab-e1ea33b15046	t
0c8964a8-3c64-4bea-8486-8bfc4df640d2	a6ad5c71-c962-4662-9a77-f56585b60e82	BZRD	EQUITY	USD	091f9fa9-ef6e-4a25-befa-6d89608603dc	t
e0e26065-896e-4956-b410-d082a0dce5fe	78229f55-a5e7-4d56-80ad-b42a2d22304d	C	EQUITY	USD	98f2df5a-3a76-4590-9b8e-7174db7099cc	t
02ed63e5-371d-41b1-b4a2-b9d9591ff093	78229f55-a5e7-4d56-80ad-b42a2d22304d	CAAP	EQUITY	USD	9e3066a5-ed1b-4120-848f-124e85a19000	t
8a232abd-99eb-4b24-a9ca-46d1574a12cf	78229f55-a5e7-4d56-80ad-b42a2d22304d	CAG	EQUITY	USD	4564b044-ec0a-4bcd-858f-1cb6180e6af8	t
a5802a08-00d2-4614-8ea9-981956d20032	78229f55-a5e7-4d56-80ad-b42a2d22304d	CAH	EQUITY	USD	85ec0313-4704-4c58-b2c5-ebefaaaf28dd	t
ee831b43-892f-478d-bb11-70a6dc1d5bb2	a6ad5c71-c962-4662-9a77-f56585b60e82	CAIB	EQUITY	USD	decb12e9-148e-4a2d-96c5-2f3ecacb7eb2	t
24f46cfe-d2cb-4724-9406-ef62f5688ed9	78229f55-a5e7-4d56-80ad-b42a2d22304d	CARR	EQUITY	USD	60893e96-ca4b-4481-a0ac-b2d37c91d88c	t
1319def8-6974-411a-a088-eec4d4b96c81	128f07df-b765-42cb-9420-3ffc8145ecc9	CASY	EQUITY	USD	655e931a-64a2-40a1-bc25-7f9b85a5894b	t
169d61d1-4125-4459-ac7d-33619cf5d5f3	78229f55-a5e7-4d56-80ad-b42a2d22304d	CAT	EQUITY	USD	34475270-6b6f-4025-82d5-66851438783a	t
0a20b928-3ae9-46d6-9428-70147aa6661b	d0e72bda-a80b-4248-8822-8282d3b87d08	CATL	EQUITY	USD	257d87ba-7698-4de8-bef5-7db929f4647b	t
3d3df295-c843-45c7-821c-537336bdfcb8	78229f55-a5e7-4d56-80ad-b42a2d22304d	CB	EQUITY	USD	9ae21ab4-36b4-4a43-87a8-bd50aec1ea97	t
56065668-6e3a-416b-9250-791b29ee5797	a6ad5c71-c962-4662-9a77-f56585b60e82	CBBHF	EQUITY	USD	8d12544b-8afd-465f-9d5a-aa2a850e7e88	t
b212abe1-8df2-476e-b904-dc9d3e089254	258bd190-fdf8-4958-8fab-fe6ca772615b	CBLNF	EQUITY	USD	959ad1b9-5de8-4bfe-962e-9f6c7c555486	t
adb99141-bd29-49be-bfd6-1817da8fd9a3	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	CBOE	EQUITY	USD	bc5e7339-0ab0-4307-b4f9-3fa809417815	t
cdafb886-c6d8-4565-86ca-cb8a871b4b4d	78229f55-a5e7-4d56-80ad-b42a2d22304d	CBRE	EQUITY	USD	1a2e1167-5ce0-4fc5-9be9-f5ff8a61802a	t
e42b479d-53ad-471f-8c1c-f1f4f856b5ee	128f07df-b765-42cb-9420-3ffc8145ecc9	CBRS	EQUITY	USD	5f382a4f-abb4-4415-b90e-1b24eb5f1804	t
80f11b5d-04e5-40af-bcf4-6b7e3bbcf7b5	78229f55-a5e7-4d56-80ad-b42a2d22304d	CCI	EQUITY	USD	e35f0d32-d29e-4baa-bee5-8c45acbfbba1	t
0e438dc0-9a74-45a3-90c3-98850b12bcad	78229f55-a5e7-4d56-80ad-b42a2d22304d	CCL	EQUITY	USD	afd13903-4a8a-4a32-a872-d753f192d5b4	t
67ff0f8e-7cd8-4f35-9a09-d9e2d3b88243	258bd190-fdf8-4958-8fab-fe6ca772615b	CCOEF	EQUITY	USD	8fa7e0fa-7f73-4b8b-ba4c-abfd068b60b4	t
7420dafb-fa2a-46ae-9244-6ae295b97747	128f07df-b765-42cb-9420-3ffc8145ecc9	CDW	EQUITY	USD	7f6951bf-8f07-4732-b7f9-fe3784069cb2	t
a1303f4c-844b-4e35-96aa-c096342d07b8	128f07df-b765-42cb-9420-3ffc8145ecc9	CEG	EQUITY	USD	b13a0aa9-9d9b-4a02-8100-9d16c393271b	t
40fb05ac-370b-4916-aded-4bd29e4f48a2	258bd190-fdf8-4958-8fab-fe6ca772615b	CEJOF	EQUITY	USD	bb79e565-0a9c-4118-94e3-607dd49d4995	t
cb834d47-b653-486a-a346-42761d6b6e28	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CETX	EQUITY	USD	8645bedf-d3e3-409e-9402-50d6e9618561	t
b7df8161-e265-4db6-b2cc-05fac2e22a41	78229f55-a5e7-4d56-80ad-b42a2d22304d	CF	EQUITY	USD	ea28c393-27d9-4ff8-b431-26c313edfc10	t
58d2f157-ee00-46b5-b541-815a2445347a	78229f55-a5e7-4d56-80ad-b42a2d22304d	CFG	EQUITY	USD	026076fa-5034-40b5-b2b6-8177331214c7	t
98244c42-071e-401c-8554-4a1edabb7a73	258bd190-fdf8-4958-8fab-fe6ca772615b	CFIGF	EQUITY	USD	1f27f251-a176-4ffc-a41d-7d40e58efbaa	t
5fd64174-2b34-4983-81f8-f3b88348e7e3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CGTX	EQUITY	USD	f319d67e-041d-444d-84ae-fa391afc90d4	t
fe7750d1-280e-464a-8d2e-715bd108ec9c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CHCI	EQUITY	USD	9e4b8687-3ab0-4479-86a9-8ea10d140ea3	t
f50d9ab1-7b35-46ab-b04b-9df549cc903e	78229f55-a5e7-4d56-80ad-b42a2d22304d	CHD	EQUITY	USD	e6574c70-c8ac-4857-941e-70f134006a86	t
0e3492cc-318d-496f-a151-297b15d1a0b1	258bd190-fdf8-4958-8fab-fe6ca772615b	CHMN	EQUITY	USD	e27f93dd-47b5-4066-b37a-089f856b5476	t
05ddce69-108c-4b7b-9ac2-9185d8beab57	258bd190-fdf8-4958-8fab-fe6ca772615b	CHRRF	EQUITY	USD	3d0c822c-a4ad-4087-a5e9-ab10b0d592e2	t
c256bced-109b-447f-a28c-351d32cbdd1c	128f07df-b765-42cb-9420-3ffc8145ecc9	CHRW	EQUITY	USD	f65ecd6c-4bab-448a-9716-1e05eabba3bf	t
06eb95ff-93f9-4612-ba0c-57ef45594e12	128f07df-b765-42cb-9420-3ffc8145ecc9	CHTR	EQUITY	USD	d965271f-2680-4f41-90e8-330a925981a5	t
df0f83a8-4a13-445b-84d1-ebb77885ccbd	78229f55-a5e7-4d56-80ad-b42a2d22304d	CI	EQUITY	USD	9af101bb-bdbd-4423-b2d5-63136e6f728f	t
9bc3e7e1-aee4-48e5-9141-214cf159c9f5	78229f55-a5e7-4d56-80ad-b42a2d22304d	CIEN	EQUITY	USD	596b71d0-606c-4a1c-a446-4c28bf17bbd6	t
25544f7c-5e79-4be0-96ff-890427c10fe5	128f07df-b765-42cb-9420-3ffc8145ecc9	CINF	EQUITY	USD	a304c85b-5f08-4697-b5bb-555877618156	t
a681ebde-386e-4b21-9643-0efd00e3e641	78229f55-a5e7-4d56-80ad-b42a2d22304d	CL	EQUITY	USD	2438c2ca-20bb-470b-a08b-5dd1782cd045	t
d2e0647c-06da-4fa1-9090-78e7b90867eb	258bd190-fdf8-4958-8fab-fe6ca772615b	CLPXF	EQUITY	USD	499f3bfd-d5d2-49f9-9146-0a46e2642faa	t
6d45781e-09a4-4acf-8fd3-709523cc26df	78229f55-a5e7-4d56-80ad-b42a2d22304d	CLS	EQUITY	USD	901df062-8bd6-4b91-96db-1467e226c627	t
6a09481a-58a1-4d4c-b0d1-c5f7ff1b0a60	258bd190-fdf8-4958-8fab-fe6ca772615b	CLVR	EQUITY	USD	01522283-1f0e-4669-96e6-3d07bca45366	t
809d7231-7b5e-4a14-9ab9-0923cd3e0cb0	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CLWT	EQUITY	USD	fbcb37be-810c-41d8-8ba1-2f466d77d375	t
79abab26-40d6-4b63-acfb-eff329b5af6b	78229f55-a5e7-4d56-80ad-b42a2d22304d	CLX	EQUITY	USD	dda9f67e-a816-4cdf-8317-b967d895c2f1	t
3f1d8875-78e9-485d-b028-5f68579d9899	78229f55-a5e7-4d56-80ad-b42a2d22304d	CMDB	EQUITY	USD	ecb4e1b6-bb48-4cbe-84fd-abec4a1c792f	t
e036f10c-9446-476a-9080-4ac485539cd8	128f07df-b765-42cb-9420-3ffc8145ecc9	CME	EQUITY	USD	f88ac237-eee1-4066-8dd0-cb6ae2932707	t
71f1113a-2ae6-4f21-821e-29a715a14bef	78229f55-a5e7-4d56-80ad-b42a2d22304d	CMG	EQUITY	USD	1a0a7bcd-d825-43c9-800c-a69708713718	t
5d6a6c23-3f04-4686-88ab-8924796dd306	78229f55-a5e7-4d56-80ad-b42a2d22304d	CMI	EQUITY	USD	267a4ff0-d5e0-4295-a64a-eafdaec1455a	t
083fd6cc-bde4-446a-8109-559e5d59ce95	78229f55-a5e7-4d56-80ad-b42a2d22304d	CMRE	EQUITY	USD	4bbcb66a-5380-4cd3-84d3-f98b4520403d	t
7b0da574-9c8f-4e13-a999-98715783ad29	78229f55-a5e7-4d56-80ad-b42a2d22304d	CMS	EQUITY	USD	df26e585-9678-4186-bc29-847b7c39b15b	t
a473193b-1572-4b50-b988-5efa960c615d	78229f55-a5e7-4d56-80ad-b42a2d22304d	CNC	EQUITY	USD	b9eee517-5310-4d87-9799-f7dff82ce58a	t
215afcb7-99a2-4a7e-8f19-c2d46fd2f63f	78229f55-a5e7-4d56-80ad-b42a2d22304d	CNO	EQUITY	USD	818a2d5c-6cf5-4735-a244-933be539925c	t
c65ae448-6f69-4b33-9a12-cd721286d6b2	78229f55-a5e7-4d56-80ad-b42a2d22304d	CNP	EQUITY	USD	4e512cd5-5d99-43c6-9364-e36820124d7c	t
1da5e097-1ae8-400b-9d49-47636ab1e84a	258bd190-fdf8-4958-8fab-fe6ca772615b	CNSMF	EQUITY	USD	c78343b1-d2e5-4b1b-b21d-e4c2372c8a05	t
baccdf4d-1af4-4cb0-bd87-84d0f98da083	78229f55-a5e7-4d56-80ad-b42a2d22304d	COF	EQUITY	USD	48d012f1-4da0-4538-ba8a-af982826fe06	t
e94beb0a-dd40-4ebd-9836-65409b3a0674	78229f55-a5e7-4d56-80ad-b42a2d22304d	COHR	EQUITY	USD	5a029f6d-5bf7-4891-aecd-30afc6c258b8	t
9056617a-5855-4b5e-8bdb-d4f534f8ccf9	128f07df-b765-42cb-9420-3ffc8145ecc9	COO	EQUITY	USD	50e5adc6-6ead-461a-984a-02fdba1afaed	t
26ee2658-d222-4cbc-9da3-e1f0f0243f35	78229f55-a5e7-4d56-80ad-b42a2d22304d	COP	EQUITY	USD	9fa57d81-3345-45d2-b9bb-475d23dd8082	t
ed96435a-1fc9-4fdf-8a62-5daaaeaf36c6	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	COPR	EQUITY	USD	73639c50-c22a-4ad7-b033-77f25d88b0b5	t
d635f58c-8068-48a0-b51b-2490567c8bec	78229f55-a5e7-4d56-80ad-b42a2d22304d	COR	EQUITY	USD	44c7121b-b432-49a2-82e1-d83b09d36cb3	t
527770a7-5cf2-4d65-8d93-f85622b06ac4	128f07df-b765-42cb-9420-3ffc8145ecc9	COST	EQUITY	USD	cad5b9f1-70ee-4cb3-8a4d-fbaff00d5b69	t
18fb2673-c497-41ab-baec-49221028cc59	258bd190-fdf8-4958-8fab-fe6ca772615b	COWPP	EQUITY	USD	478d9cb0-2a3b-46e1-8495-13a213cf9f9e	t
005689b7-d13e-4ec9-9607-ae3720053010	258bd190-fdf8-4958-8fab-fe6ca772615b	CPADF	EQUITY	USD	00881f0f-9b4d-4b87-bdd4-016f7e1cf8c8	t
509591e0-c606-4709-8e1a-df8343a44564	78229f55-a5e7-4d56-80ad-b42a2d22304d	CPAY	EQUITY	USD	6bb46719-406b-43ef-baa2-3fcfc2a054c2	t
557b02f8-af91-44ac-a661-61bdab05622a	128f07df-b765-42cb-9420-3ffc8145ecc9	CPRT	EQUITY	USD	62172222-5937-46d7-8f33-301eac90f97d	t
d37fe9ca-c05a-4adf-8e4e-cbbf558a7b1f	78229f55-a5e7-4d56-80ad-b42a2d22304d	CPT	EQUITY	USD	a047677d-3a6b-4a93-9a38-31235562f087	t
2f65a0b8-dcc6-4cce-8eb4-1ab71d073cb3	78229f55-a5e7-4d56-80ad-b42a2d22304d	CRD.A	EQUITY	USD	cdf4d26c-4c2f-4378-a89c-8fc96c06de4a	t
3ae00f1b-1baf-4594-99b9-bac41f348e7d	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	CRF	EQUITY	USD	e461c0c2-305f-48bc-bd5e-eb12f200894b	t
05bc1429-dc0a-4047-99f9-722909723b68	78229f55-a5e7-4d56-80ad-b42a2d22304d	CRH	EQUITY	USD	7f372de5-ce17-4c7a-ae12-beb9fc377c5e	t
d6989ee6-3364-4617-8d87-f0f5c32be19b	78229f55-a5e7-4d56-80ad-b42a2d22304d	CRL	EQUITY	USD	f6b88dfb-caba-4014-8d03-32f3a4a32cc2	t
b30df051-713d-40b7-898e-669c97212230	78229f55-a5e7-4d56-80ad-b42a2d22304d	CRM	EQUITY	USD	c7b92311-d468-4383-860d-dd8863eb3935	t
e57c8975-a9d9-4586-8cf9-aaffedb60ecf	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CRMLW	EQUITY	USD	23546d2e-35cf-440e-985f-6436d5ab633e	t
6b8ebe25-18b2-44f4-a266-f715e0e10b32	128f07df-b765-42cb-9420-3ffc8145ecc9	CROX	EQUITY	USD	cab4b6d1-ca0e-4a7a-a6df-0aac53c5826e	t
2d458edf-a536-4045-9bd3-7b36e6c71620	258bd190-fdf8-4958-8fab-fe6ca772615b	CRSQ	EQUITY	USD	14d76977-0083-4775-a697-5d9ce76627fe	t
fbf9f6fa-92f2-4592-81ad-a49758fd3d3a	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	CSCIF	EQUITY	USD	623c3908-de12-4383-acfd-421d932e63af	t
9d7a3802-45c8-45b7-9c41-43aad6d71f0e	128f07df-b765-42cb-9420-3ffc8145ecc9	CSCO	EQUITY	USD	157c027d-7f36-4658-9301-4012b0f771b9	t
8158256d-ae09-453b-a382-b059a283b8bd	128f07df-b765-42cb-9420-3ffc8145ecc9	CSGP	EQUITY	USD	8b468eec-85bb-4f9f-9cc1-e25c05fe7e1b	t
636387fc-bdbf-49b3-91f7-ca243abd2cd1	128f07df-b765-42cb-9420-3ffc8145ecc9	CSX	EQUITY	USD	59cbf0bb-dcc1-4d8b-ba28-f8cc4b52a924	t
e72c2eba-55f1-4f2f-b477-4e3de421e42d	d0e72bda-a80b-4248-8822-8282d3b87d08	CTAAU	EQUITY	USD	93d30eac-70a7-452d-9b85-fa2bb72e7590	t
77903247-7ad4-42ed-9bc5-2ecc51e8e0d7	128f07df-b765-42cb-9420-3ffc8145ecc9	CTAS	EQUITY	USD	90828087-0cc5-44fc-959f-f5990bb72cbd	t
10874c1b-176a-4a9d-a4ef-fabe2d7862cd	258bd190-fdf8-4958-8fab-fe6ca772615b	CTAZF	EQUITY	USD	20f317f4-d843-4f54-83ff-7caa24ffb62a	t
956c0ceb-90c8-4537-90a6-74ddb63fcb40	78229f55-a5e7-4d56-80ad-b42a2d22304d	CTOS	EQUITY	USD	20c98210-0943-4a31-8d4b-435bfe3afec5	t
482851b6-4063-4829-84fc-d544311ae98b	128f07df-b765-42cb-9420-3ffc8145ecc9	CTSH	EQUITY	USD	fa6f976e-7283-45cb-a67d-6c27079fa4a2	t
de68f221-10b0-43af-b4b7-04dd79f8a81a	db939731-a169-4b75-b7e3-c5f65b75881a	CTUY	EQUITY	USD	476ca52a-7368-4c08-a7e0-5713d8bb483a	t
51d37b22-5d5f-499f-83ce-6cd8ecb437b8	78229f55-a5e7-4d56-80ad-b42a2d22304d	CTVA	EQUITY	USD	dab5db89-a2f4-4db9-9be6-83a7df976355	t
ff4d8a97-16f0-4396-9e61-49426c5da6f8	78229f55-a5e7-4d56-80ad-b42a2d22304d	CVNA	EQUITY	USD	bba8a075-531e-4ed0-a77f-dc2c66702a9a	t
19268bf2-2e56-493b-a498-6bddb2759a00	78229f55-a5e7-4d56-80ad-b42a2d22304d	CVS	EQUITY	USD	34bd8693-5c8e-4f53-b2e5-599bb3712a8a	t
5f103e68-c4c0-47d1-89e1-9215b3af62af	78229f55-a5e7-4d56-80ad-b42a2d22304d	CVX	EQUITY	USD	2bebedb5-0b39-41e6-8e92-dcf536b69eed	t
afda3a1a-8196-4547-9ed6-835cc4c49f54	258bd190-fdf8-4958-8fab-fe6ca772615b	CWNOF	EQUITY	USD	8980650f-ad6a-497c-a7f4-2ec26ec5ba1c	t
99ddbdbb-6cfb-43a0-83c2-28c49d4aa14a	2d45ddda-336b-420b-9e1b-3f16fcd571f8	CYCUW	EQUITY	USD	d98401ad-ab3a-4a7c-996d-a52f917a4da4	t
ffe8be73-f54a-4204-bff1-2b121de7f761	78229f55-a5e7-4d56-80ad-b42a2d22304d	D	EQUITY	USD	6d06aec0-3625-495b-92cd-44c440a8a7b7	t
d188f903-cd2a-41fa-a43a-0a5417a34d9c	78229f55-a5e7-4d56-80ad-b42a2d22304d	DAL	EQUITY	USD	a8602bf7-5f37-4517-812f-4fa12f32f121	t
8d80e312-c3e7-41b6-bd72-d6dfc3c40480	128f07df-b765-42cb-9420-3ffc8145ecc9	DASH	EQUITY	USD	dac0bb04-c387-4771-9914-82543fd81168	t
502ea9c8-8458-4b48-b5e6-5a8dcfa2b54c	78229f55-a5e7-4d56-80ad-b42a2d22304d	DD	EQUITY	USD	113489be-a4fe-4ebd-826c-ce33d8c8b0c2	t
4fc8d13c-b73a-470a-a0ea-a7a50ebc99d1	78229f55-a5e7-4d56-80ad-b42a2d22304d	DE	EQUITY	USD	cdc5c69d-70ed-465d-be49-f9c5dffc4a64	t
4f5bd0c6-2ba8-4af3-80e7-1a2cc0f7915d	78229f55-a5e7-4d56-80ad-b42a2d22304d	DECK	EQUITY	USD	ef51b0a4-ac4e-4fd3-8562-885b48b210e0	t
a67ea2af-ed3a-4fb1-bb98-72594b85c549	258bd190-fdf8-4958-8fab-fe6ca772615b	DEDVF	EQUITY	USD	05f26dc4-a994-411c-8a30-9f8ece83c3f0	t
a7849c82-d448-4acc-8564-e2063b3506ff	78229f55-a5e7-4d56-80ad-b42a2d22304d	DELL	EQUITY	USD	190ce328-1b96-49b2-8263-8b307e14d8c1	t
9d525016-6908-4c1a-8f40-443bc1dc0f28	258bd190-fdf8-4958-8fab-fe6ca772615b	DEMO	EQUITY	USD	de78b000-7fc0-429f-b8d1-8afb7a48dc03	t
02ad19ad-b7a2-420c-af1a-8517ad192ecb	78229f55-a5e7-4d56-80ad-b42a2d22304d	DFIN	EQUITY	USD	ea21d840-940a-4a17-b147-1f0cd2b84ca1	t
89057b4f-593b-4bda-9f8a-04db4bac72d2	78229f55-a5e7-4d56-80ad-b42a2d22304d	DG	EQUITY	USD	9c1e2f11-92e5-4ece-a7f2-a0e0e00a16f9	t
d2a8dede-8a82-46eb-aff1-eba0aa4ee093	78229f55-a5e7-4d56-80ad-b42a2d22304d	DGX	EQUITY	USD	442b7472-2408-4f49-9ead-4aeb0de12f7f	t
5965a996-073a-4e49-a6de-85f25d02d4e9	78229f55-a5e7-4d56-80ad-b42a2d22304d	DHI	EQUITY	USD	f085e9f2-60a7-4d49-a8b9-bbd495f0cef3	t
51e544f9-2354-4b6c-9c24-e13c16c50461	78229f55-a5e7-4d56-80ad-b42a2d22304d	DHR	EQUITY	USD	95354c4f-7052-4b0b-aad7-d000760ec2f7	t
5cb3f166-d1de-48fd-8fd0-0296b26e7322	258bd190-fdf8-4958-8fab-fe6ca772615b	DICCF	EQUITY	USD	23edb27b-0d49-45d4-a4f0-01d25886dcb4	t
9b524273-a671-4e72-be14-ea570ba8d69e	78229f55-a5e7-4d56-80ad-b42a2d22304d	DIS	EQUITY	USD	1e990a72-d09c-4c03-95b1-03af5b235afa	t
65e45bb2-08db-43f7-b869-46f84628f559	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	DIT	EQUITY	USD	b6f3877c-360a-40d6-bbb0-6a84a18c8faf	t
fdb4fbe9-66e3-460e-8f97-c15d83010fcf	128f07df-b765-42cb-9420-3ffc8145ecc9	DJI	EQUITY	USD	dd6e89d0-1b03-4428-8fdc-f110a4c271e3	t
9f98decf-8eb7-4c2f-9d0a-1de8e2938320	128f07df-b765-42cb-9420-3ffc8145ecc9	DLL	EQUITY	USD	5fd2a995-c22b-41cb-aec7-70ae8ef68d97	t
61f56ff7-4709-483b-93dc-f3fb7675cbe6	78229f55-a5e7-4d56-80ad-b42a2d22304d	DLR	EQUITY	USD	37307cd0-01c1-4a33-9db4-f6aaec36c17f	t
664f6007-302a-4a23-912c-f88effe6a9e7	128f07df-b765-42cb-9420-3ffc8145ecc9	DLTR	EQUITY	USD	68f97246-6969-41bf-b11e-4070fb01bc60	t
8e0609b3-1ab4-4487-9325-1284f0ebae6e	db939731-a169-4b75-b7e3-c5f65b75881a	DNRGF	EQUITY	USD	e46fbb7b-2ef4-42d6-928a-fda71e03f29a	t
f6e97eb1-3623-41fa-a2e1-24ea98430972	78229f55-a5e7-4d56-80ad-b42a2d22304d	DOC	EQUITY	USD	abc1766e-7e0e-410c-bb83-00079cd0a51d	t
5550b1c5-5580-4530-b4dc-24a9a189056c	128f07df-b765-42cb-9420-3ffc8145ecc9	DOT	EQUITY	USD	cd90fd80-ba16-47fc-9ce8-99c6ca1d7519	t
9f94ab43-17d9-46be-90e2-36a5c63c18ae	78229f55-a5e7-4d56-80ad-b42a2d22304d	DOV	EQUITY	USD	d1a19a9d-42e7-4006-ba9f-6c2c1050d9e8	t
b78a43bf-0548-4070-b05c-d505a65b1eb5	78229f55-a5e7-4d56-80ad-b42a2d22304d	DOW	EQUITY	USD	0d826e8c-ade2-46fc-af6d-07950362e18c	t
cce5d128-6cbd-4e00-af61-06ffaa710483	128f07df-b765-42cb-9420-3ffc8145ecc9	DPZ	EQUITY	USD	ded83c75-8e3f-4ada-aae0-beb467c82690	t
c2291ad5-7d42-46b2-ad3a-af496675e486	78229f55-a5e7-4d56-80ad-b42a2d22304d	DRI	EQUITY	USD	0bfd717f-62cc-4a7d-beb1-955ce90f54d0	t
712e631b-c70c-456d-8374-81d31f2f4ff9	258bd190-fdf8-4958-8fab-fe6ca772615b	DRMTY	EQUITY	USD	338954e6-2823-4d2d-96e5-205cf85da0cc	t
673c3680-cde7-44f2-affa-25b05c2c9bb8	2d45ddda-336b-420b-9e1b-3f16fcd571f8	DRUG	EQUITY	USD	8a639d6a-108f-4649-acba-e8826385ba5e	t
e5c573ce-cda0-4298-af04-6378bfbfdb81	258bd190-fdf8-4958-8fab-fe6ca772615b	DSCSY	EQUITY	USD	53c1713c-03d7-48d1-a9cd-3f295d235270	t
24041c5f-cf36-4fa2-924c-592571fcfaee	78229f55-a5e7-4d56-80ad-b42a2d22304d	DTE	EQUITY	USD	d9347dcb-712c-4eab-9c9c-675518d2b82d	t
dfbe8c3d-702f-4c06-8a66-1a3e37c57328	78229f55-a5e7-4d56-80ad-b42a2d22304d	DUK	EQUITY	USD	901896fd-56a2-4e25-83b2-42919434ebda	t
8e01d408-caba-42be-ada4-cc35e22041bd	78229f55-a5e7-4d56-80ad-b42a2d22304d	DVA	EQUITY	USD	7293dc47-6d2e-4a34-847b-21ac50fe4c47	t
57d4126a-fec6-4f74-8e53-7c794f44f318	78229f55-a5e7-4d56-80ad-b42a2d22304d	DVN	EQUITY	USD	570831dc-2a77-4adc-91db-fa0dd4679c54	t
95841ce7-337d-49c7-b8b1-ce147329d003	258bd190-fdf8-4958-8fab-fe6ca772615b	DVVDF	EQUITY	USD	1354fb5a-aa46-45c3-aa9a-2797106bce97	t
5e73f5d6-b116-49f3-9f8a-6a68bc5c2dff	128f07df-b765-42cb-9420-3ffc8145ecc9	DXCM	EQUITY	USD	ad7529d2-aae9-412b-840a-dc62963be0f7	t
68e8a533-b22b-4634-b425-18b2c351e2ee	78229f55-a5e7-4d56-80ad-b42a2d22304d	E	EQUITY	USD	901b37b7-2a07-427f-907c-af69eeec7d44	t
dcddca4b-698c-4168-859f-353891d64fc3	128f07df-b765-42cb-9420-3ffc8145ecc9	EA	EQUITY	USD	3ba27e3e-f901-4ce6-9348-444ebce9982d	t
f514da07-95b4-4833-b883-25e78a882b61	128f07df-b765-42cb-9420-3ffc8145ecc9	EBAY	EQUITY	USD	e8b02976-0ea3-4a63-baa3-be55ee604c54	t
b69e5367-b69e-4132-8f1f-9b817130f04c	78229f55-a5e7-4d56-80ad-b42a2d22304d	ECCC	EQUITY	USD	74cc869c-a9e4-4a5f-8bd4-7b95975fbd30	t
85e17b93-920d-4cbd-8c62-37f148070a72	128f07df-b765-42cb-9420-3ffc8145ecc9	ECHO	EQUITY	USD	de5ef827-7a93-4ad3-847b-596b86f15269	t
10fff64d-30ff-48ad-8470-8da40538354f	78229f55-a5e7-4d56-80ad-b42a2d22304d	ECL	EQUITY	USD	178f68e4-f4e5-44fd-ab87-8db6cf787642	t
de8f611f-8ae6-43ab-8303-7526ef28a2ec	78229f55-a5e7-4d56-80ad-b42a2d22304d	ED	EQUITY	USD	cdac4707-9ef4-44ec-aa78-6fbd24cdd36c	t
508b5b1e-340d-48c7-a823-328d97df6345	2d45ddda-336b-420b-9e1b-3f16fcd571f8	EDRY	EQUITY	USD	559ea40c-46f2-44aa-9ba8-b710abc59ed1	t
8d01c43d-8fdc-4be4-81a5-f0b92ddd51b8	db939731-a169-4b75-b7e3-c5f65b75881a	EDVMF	EQUITY	USD	d284e5d4-5a0b-4f7c-bd5d-d7f98d49be68	t
f8f5719c-493a-4377-88ba-e3df5b5ac82f	128f07df-b765-42cb-9420-3ffc8145ecc9	EEFT	EQUITY	USD	1fad3d00-e5f6-496b-bb31-f03ffb21c1c8	t
318d189f-00a0-4ee2-b24d-1c202a063596	2d45ddda-336b-420b-9e1b-3f16fcd571f8	EEIQ	EQUITY	USD	406ddd70-0330-4312-a4b1-4cbad212cc43	t
b1224757-2876-4e81-86f8-ad32d5fcede7	78229f55-a5e7-4d56-80ad-b42a2d22304d	EFX	EQUITY	USD	997b300f-eb9a-41cb-abb0-6908a0bbbeb3	t
9239f584-0d89-45ab-863c-a12bf81c88d6	78229f55-a5e7-4d56-80ad-b42a2d22304d	EG	EQUITY	USD	77043248-f7ad-47be-81e3-bd9aaba28453	t
1a8c5fd9-93b7-4848-8a22-ee96327f443f	258bd190-fdf8-4958-8fab-fe6ca772615b	EGOC	EQUITY	USD	5f4d67a2-b594-4a70-9862-f9e2990bc7af	t
1a7f9c04-fe8e-4f02-8548-dc868b8beba3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	EHLD	EQUITY	USD	4d6af017-d15f-4bb3-917b-05bd18f1e460	t
41b4b528-424e-4f86-b017-e6652e839288	78229f55-a5e7-4d56-80ad-b42a2d22304d	EIX	EQUITY	USD	07550546-9f1e-4f3d-9eee-245e0784984d	t
2027a731-e728-498a-880c-39a7eae3873b	258bd190-fdf8-4958-8fab-fe6ca772615b	EKZRF	EQUITY	USD	b26413b4-0224-41ec-aad5-0c74ffda03d4	t
de98fbbd-3dcb-453e-8175-75005a231152	78229f55-a5e7-4d56-80ad-b42a2d22304d	EL	EQUITY	USD	a6b734b5-3c57-4d98-860e-3b88092bb41d	t
d2de3131-c7db-4c71-a347-586554c1a275	78229f55-a5e7-4d56-80ad-b42a2d22304d	ELV	EQUITY	USD	68064314-85bf-412f-9bd4-b36e902638ff	t
f59df607-7bb3-4df7-b0ce-aa6f62ac10be	78229f55-a5e7-4d56-80ad-b42a2d22304d	EME	EQUITY	USD	cf0f1f9b-ed6e-45bb-bda5-a14e6fb9cbdb	t
85d64fb8-8dd2-4d45-892a-2a96e37f1c50	78229f55-a5e7-4d56-80ad-b42a2d22304d	EMR	EQUITY	USD	e60aa497-8cd8-407b-a077-5607bc489b03	t
f56601aa-0706-4146-95ee-c398d09d2320	258bd190-fdf8-4958-8fab-fe6ca772615b	ENHD	EQUITY	USD	cb4db894-ce7c-4f03-9b4f-1b129dd3272b	t
36c739f3-4056-463f-8de4-a087f9c2dad8	258bd190-fdf8-4958-8fab-fe6ca772615b	ENSV	EQUITY	USD	728bc747-18ea-4e4b-bb60-ef9ebc5a56a5	t
165efd9d-bc3f-4b5b-8d96-5f69b15e53df	258bd190-fdf8-4958-8fab-fe6ca772615b	ENTEF	EQUITY	USD	5ae42baa-2241-4ca2-a97b-c9f9e2254c1f	t
a154318b-ed95-40f0-817d-0ec2a27e04c1	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ENVB	EQUITY	USD	5a5686ae-e720-451c-83ba-42d9c54d729f	t
635756ab-aaf5-461b-a747-3d1205f72f94	78229f55-a5e7-4d56-80ad-b42a2d22304d	EOG	EQUITY	USD	961173bb-46ef-4c4a-b181-d2f653171db4	t
e47f3ee2-54bb-46a8-97d7-32e402d5a0c0	78229f55-a5e7-4d56-80ad-b42a2d22304d	EOT	EQUITY	USD	db964e8a-7111-4ebb-98d5-8ac1664261b5	t
f95ba5cf-5054-4c2d-ac54-036eeae0640d	258bd190-fdf8-4958-8fab-fe6ca772615b	EPTI	EQUITY	USD	178970ae-8e61-48c2-8d70-1d841033618b	t
c594c29e-2ef5-44df-bd60-25dec3cfcc8f	128f07df-b765-42cb-9420-3ffc8145ecc9	EQIX	EQUITY	USD	52c20c60-f7a0-4940-a369-209231a6652c	t
ff921b0f-54bf-4a7c-ab78-8e03ee871f80	78229f55-a5e7-4d56-80ad-b42a2d22304d	EQR	EQUITY	USD	605b9f71-cb74-453f-9005-89068c80173e	t
17322790-ccfc-4905-b0a7-6c29e6904f77	78229f55-a5e7-4d56-80ad-b42a2d22304d	EQT	EQUITY	USD	1c556868-22cf-4ecd-af8a-904e3a4ecefe	t
e5452285-8f96-4a55-961f-236a6fadd459	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	EQTRF	EQUITY	USD	4b6d62eb-fbd5-4a4d-ba9b-6df43187a0b5	t
e461a9e4-917e-4a09-a242-6ac404196779	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	ERC	EQUITY	USD	1a802b15-5e87-442b-80a2-fd40a8d09db6	t
3a8fcad5-0381-4814-94db-5e1f7843aeb1	128f07df-b765-42cb-9420-3ffc8145ecc9	ERIE	EQUITY	USD	1a128a7d-ec7e-4157-82f7-7321857847a3	t
4f9f3c53-d152-4de5-a5c5-57b279cb6360	78229f55-a5e7-4d56-80ad-b42a2d22304d	ES	EQUITY	USD	9402d308-ecff-4f08-97aa-c96e4b2f8ed7	t
4ca2caf1-e5f5-49ef-af66-4eac0fe8b451	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ESEA	EQUITY	USD	a4645b38-33a2-4928-be6d-031c137b5c89	t
82cf774c-23a9-488d-94b2-ef7d35d1b599	78229f55-a5e7-4d56-80ad-b42a2d22304d	ESS	EQUITY	USD	d0553a5e-7fff-4359-91ae-02023b9c7348	t
f2b4e92a-8956-4c35-bf29-447a3c63a625	78229f55-a5e7-4d56-80ad-b42a2d22304d	ETN	EQUITY	USD	85f9f03d-ba55-41df-92ba-caf653bed171	t
3933aef1-9be2-470c-a0de-edaffe597791	78229f55-a5e7-4d56-80ad-b42a2d22304d	ETR	EQUITY	USD	454ffb04-784e-4f1c-8e3c-f067dad15342	t
31747bee-dab8-4a19-8b16-bbf9dee5a426	258bd190-fdf8-4958-8fab-fe6ca772615b	EVCO	EQUITY	USD	cbebed25-d307-4fad-b594-a3aeb9fac9ce	t
57b5fb2c-e4f0-431e-8bac-ba558521837a	128f07df-b765-42cb-9420-3ffc8145ecc9	EVRG	EQUITY	USD	9b9a84ca-2850-4ec6-892e-7781b0d79629	t
ff83a853-b48c-49da-828b-1637bd6b4bdf	db939731-a169-4b75-b7e3-c5f65b75881a	EVRYF	EQUITY	USD	5da3108d-4c68-4e75-bff0-a9d9ffbeb5ed	t
b65b0496-e9ab-4ede-a148-686154284593	258bd190-fdf8-4958-8fab-fe6ca772615b	EVTWF	EQUITY	USD	9d72ad55-63a8-424f-a5ff-a2a98f8de4c9	t
7b322a3d-6a21-4eed-bcb3-70432d9d7d32	78229f55-a5e7-4d56-80ad-b42a2d22304d	EW	EQUITY	USD	c0d666ff-a81b-4c94-bed1-3c45151a3c84	t
6dd2cbde-80e2-46da-bb59-e132930f8765	128f07df-b765-42cb-9420-3ffc8145ecc9	EXC	EQUITY	USD	f3bc795f-d240-4ec8-b926-ab5b5435623e	t
37b6cd1f-854a-438e-9eb3-199a62c742a5	128f07df-b765-42cb-9420-3ffc8145ecc9	EXE	EQUITY	USD	302ca865-ea80-4ff0-86bf-84cf1142640d	t
4ed96609-af99-4b38-94d2-a8a09a3f8cd7	78229f55-a5e7-4d56-80ad-b42a2d22304d	EXPD	EQUITY	USD	92cf65a8-4327-45a0-8846-798906e07368	t
ceb3a334-0422-465a-97e7-46ff2982f0f8	128f07df-b765-42cb-9420-3ffc8145ecc9	EXPE	EQUITY	USD	c8ef060c-c012-4d0a-b8a8-5ee2c342e2e0	t
574184e6-6925-42be-9e99-0c61b5b5cb7f	78229f55-a5e7-4d56-80ad-b42a2d22304d	EXR	EQUITY	USD	740ede49-0e0a-450c-a777-068d18811edd	t
26da98ca-164f-40e0-81b9-c1dd21da11e5	128f07df-b765-42cb-9420-3ffc8145ecc9	EXX	EQUITY	USD	f68a3502-4de3-466a-b599-8dceae815f10	t
007fda85-3219-4294-8e85-16ea7c204146	2d45ddda-336b-420b-9e1b-3f16fcd571f8	EXYNW	EQUITY	USD	bb5fc2c1-9b7a-4646-8978-403c5426dc99	t
8061ab79-d288-48a7-9a8c-1706a67dcba7	78229f55-a5e7-4d56-80ad-b42a2d22304d	F	EQUITY	USD	6a9a3299-3850-4ad6-b645-c77a28ab2724	t
081f3280-83c9-4d36-8afa-2a6de06ac1e2	d0e72bda-a80b-4248-8822-8282d3b87d08	FACT	EQUITY	USD	dfd0dd9c-3412-46cf-a486-e5f5f54fa803	t
97245259-c6ca-4d6d-8bbc-0220117c2177	128f07df-b765-42cb-9420-3ffc8145ecc9	FANG	EQUITY	USD	4f06776a-7b01-4d77-8eb6-4076c548dace	t
89a1fabf-fdab-4acb-bb01-7b0778429a4b	128f07df-b765-42cb-9420-3ffc8145ecc9	FAST	EQUITY	USD	b581aede-bdde-4eb3-8720-e757056402a4	t
c0e495f7-dfdb-4da4-8bd1-bf2ccfb094c2	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	FAX	EQUITY	USD	10ecc3b2-fe9a-4051-99c2-7560282edbb5	t
fcdd0f26-3eb6-4480-9d88-c4cc94be3fdb	258bd190-fdf8-4958-8fab-fe6ca772615b	FCELB	EQUITY	USD	c1d95b65-927b-4d46-b410-9125212efc13	t
13c7fc5e-fa92-443b-a79f-0c84be3a2e3e	78229f55-a5e7-4d56-80ad-b42a2d22304d	FCX	EQUITY	USD	6bf3a9bc-9d0a-43d2-9887-6fa507db3865	t
18171428-d5d0-4073-b197-d83be80f9d31	78229f55-a5e7-4d56-80ad-b42a2d22304d	FDS	EQUITY	USD	0c032ea5-db6c-4bca-89f6-a20cf407395d	t
aedf0abc-85ff-40f0-b2ee-b18146f412f0	78229f55-a5e7-4d56-80ad-b42a2d22304d	FDX	EQUITY	USD	5b1e71dd-a320-4212-adce-4196e3f689ff	t
e02e7e06-aba5-46a3-bd72-3d2ed83fc448	78229f55-a5e7-4d56-80ad-b42a2d22304d	FDXF	EQUITY	USD	cdc2e282-5902-4041-bbca-e3d834b9d495	t
bd559455-400c-4daa-af53-5a143d8c3170	78229f55-a5e7-4d56-80ad-b42a2d22304d	FE	EQUITY	USD	166ecd27-4bdd-45f7-a47b-1a7dc578180a	t
1c09a238-7e6f-4535-8fe0-df01d7366d66	d0e72bda-a80b-4248-8822-8282d3b87d08	FERAR	EQUITY	USD	08d0eb21-fc69-4311-ae08-00f483e35f78	t
ca344d02-b6cb-4273-8447-dc79302bdc8f	128f07df-b765-42cb-9420-3ffc8145ecc9	FFIV	EQUITY	USD	8f949afa-d7fd-43e6-aca2-52a44c4568cf	t
1a2a29e2-3158-435c-9919-1deb3b604092	78229f55-a5e7-4d56-80ad-b42a2d22304d	FICO	EQUITY	USD	afdc60e3-a5ef-4f44-9b92-9d21c5c0bdc9	t
abb1a935-0246-4897-95ed-efe640df187b	a6ad5c71-c962-4662-9a77-f56585b60e82	FINN	EQUITY	USD	95e5d0cb-465b-4095-ae4c-c1590e5fd62a	t
9d8f7062-6045-4dcd-83d7-aea973b31f95	78229f55-a5e7-4d56-80ad-b42a2d22304d	FIS	EQUITY	USD	d570a434-fe9f-4102-bd9d-baa7e81d7bb3	t
33951b8b-8d41-4775-a2c0-805f74c00e99	128f07df-b765-42cb-9420-3ffc8145ecc9	FISV	EQUITY	USD	b4491aba-1973-4a6c-8208-06e0e3b082c9	t
3d90e1e6-8892-4109-a010-b373420e0f76	78229f55-a5e7-4d56-80ad-b42a2d22304d	FITB	EQUITY	USD	9d59a239-3d9b-420c-8500-85f6e2cf7656	t
950ebc8e-9b50-4a27-ba9c-2c2647e48e69	78229f55-a5e7-4d56-80ad-b42a2d22304d	FIX	EQUITY	USD	b23c9638-14a9-4df3-aaea-2150e7f0b6aa	t
90d70d49-1f44-441a-bf54-5f3f222dd4e9	258bd190-fdf8-4958-8fab-fe6ca772615b	FJTNF	EQUITY	USD	c1528476-fbf6-4f8f-a77f-3260917036e9	t
83dfd62f-d664-4670-a049-72e0ca1722a2	128f07df-b765-42cb-9420-3ffc8145ecc9	FLEX	EQUITY	USD	487185e5-ce56-4c3d-9695-19190609a19e	t
c166cb18-af70-445c-82d9-9d746a48a4be	78229f55-a5e7-4d56-80ad-b42a2d22304d	FLG	EQUITY	USD	7eafe51a-dc7a-44ec-af75-907657ebfc8b	t
7b44f2e3-4efd-46c7-9098-7642a6a6b389	258bd190-fdf8-4958-8fab-fe6ca772615b	FLMP	EQUITY	USD	ba36dd77-26e1-4f1e-bac2-496f5b9b11d0	t
9e5c81f0-3be1-4d15-abba-66a5cabaf8a2	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	FMCCN	EQUITY	USD	75b922f0-7e58-461e-8840-b560dbc8790a	t
ce92f486-71e8-4d3c-8df6-d9a49a2362ba	128f07df-b765-42cb-9420-3ffc8145ecc9	FNKO	EQUITY	USD	bb69d99e-66c3-4ce0-aaba-61c6ce2b032d	t
f14bccaf-5c6e-4240-8bc4-538f8e2901f4	2d45ddda-336b-420b-9e1b-3f16fcd571f8	FOFO	EQUITY	USD	62ac93c7-f135-4877-9cfa-9cb81e2b993c	t
c5f9a330-729d-4259-b828-9d3f023f4441	128f07df-b765-42cb-9420-3ffc8145ecc9	FOX	EQUITY	USD	4bcb8040-ac2d-4ba2-8eeb-7b543a2de296	t
97057daf-c01d-4158-8b2c-f24d98bc87e3	128f07df-b765-42cb-9420-3ffc8145ecc9	FOXA	EQUITY	USD	4bcb8040-ac2d-4ba2-8eeb-7b543a2de296	t
b2cdf02d-0465-47ec-aadd-454bdae9680a	258bd190-fdf8-4958-8fab-fe6ca772615b	FPRUY	EQUITY	USD	09ec8169-385c-49bf-9b21-b2609146ee14	t
f97d51a1-32d9-4f92-b204-02065adf6c3a	128f07df-b765-42cb-9420-3ffc8145ecc9	FRD	EQUITY	USD	e2e12e7e-72b3-496b-9f45-22ff1dc9ea7a	t
a24b63a1-a21c-41ad-b5d0-451c40459a71	78229f55-a5e7-4d56-80ad-b42a2d22304d	FRT	EQUITY	USD	1dc8946a-c00e-49ff-b19d-24cfa463eaa8	t
c4a2d754-6ff4-4a55-a29a-980bcf10a8cc	78229f55-a5e7-4d56-80ad-b42a2d22304d	FSCO	EQUITY	USD	703fe4e5-9c21-404b-9bfa-e0e07ae29b65	t
51a77d07-290e-4805-9a52-01d29d5a6847	128f07df-b765-42cb-9420-3ffc8145ecc9	FSLR	EQUITY	USD	20127653-447d-405d-af84-4f70b512da4e	t
acc70339-b7f4-48b0-98ee-eab48de18b10	128f07df-b765-42cb-9420-3ffc8145ecc9	FTAI	EQUITY	USD	bf64f01c-100f-49b8-9977-e6d842aa6eaf	t
e5cac713-19a8-4781-8533-1a7d56041a1c	128f07df-b765-42cb-9420-3ffc8145ecc9	FTNT	EQUITY	USD	d9ce79f6-87af-441d-bd38-607e1dabc52f	t
2f1125ad-8c66-461d-b83a-4bc974b52e1a	78229f55-a5e7-4d56-80ad-b42a2d22304d	FTV	EQUITY	USD	db718f8f-0c74-47e9-a0a2-cc61f8e3bdc7	t
8e5c10cc-0e35-4c9c-aa21-5228776421c4	78229f55-a5e7-4d56-80ad-b42a2d22304d	FUN	EQUITY	USD	8c7a1b3a-2052-4f0c-8e77-d4ee490040d4	t
8888f224-219b-4dea-9edb-209649289627	d0e72bda-a80b-4248-8822-8282d3b87d08	FUTU	EQUITY	USD	b03ad897-2fef-4eb9-aa66-ccf72f5d9d7f	t
90ff227a-f7cc-43be-8d87-25fd4c0328d0	78229f55-a5e7-4d56-80ad-b42a2d22304d	FVRR	EQUITY	USD	f25b7646-5156-4999-b73e-9294102750be	t
3424ff1e-132f-4390-b013-8a56ceddc455	78229f55-a5e7-4d56-80ad-b42a2d22304d	FX	EQUITY	USD	4348785c-ce15-43f9-91a5-98e148c93597	t
84c39d5d-30fe-4444-b10a-257980635d1a	78229f55-a5e7-4d56-80ad-b42a2d22304d	G	EQUITY	USD	39e685da-c8b3-4c7a-a4af-5a5e153a082c	t
8076790c-6122-4985-a892-aadce9fe5053	d0e72bda-a80b-4248-8822-8282d3b87d08	GAIA	EQUITY	USD	79a846b8-f9ec-4c00-8021-e9c11e1852b2	t
ba003694-18eb-4f04-9ffa-002da74cad91	258bd190-fdf8-4958-8fab-fe6ca772615b	GAPJ	EQUITY	USD	b5cad0c9-645e-4460-b00a-dd6840355d76	t
8903cc3d-b8ad-472e-8c35-53b976280885	78229f55-a5e7-4d56-80ad-b42a2d22304d	GD	EQUITY	USD	e3cf4a9a-5d34-4a10-8ca1-284621dadf6e	t
c598b51d-6697-4e4a-bdc9-ec45ae272545	78229f55-a5e7-4d56-80ad-b42a2d22304d	GDDY	EQUITY	USD	5d3f3c1d-825d-4811-afc0-0bb2858f60da	t
400fc51a-798c-4fd7-838a-7f6389992bb9	128f07df-b765-42cb-9420-3ffc8145ecc9	GDRX	EQUITY	USD	410fc716-2958-419d-a08d-3a5fa1dcd88f	t
2960c9e6-970e-4997-827f-32e6563870c8	2d45ddda-336b-420b-9e1b-3f16fcd571f8	GDTC	EQUITY	USD	8f62013f-b648-4c93-af12-3f0d03a1f6bf	t
10f4d505-a3fd-4cd6-b704-50721f2d6d8e	78229f55-a5e7-4d56-80ad-b42a2d22304d	GE	EQUITY	USD	9a2c46a4-fb3e-4d44-b9ca-cc858109d99e	t
9278b387-1fbb-430f-a046-d22928f84010	128f07df-b765-42cb-9420-3ffc8145ecc9	GEHC	EQUITY	USD	3742efb8-2b74-49aa-9725-a7d3d63a5595	t
0583ee0b-9ce4-4797-a4a6-d794832e8f27	128f07df-b765-42cb-9420-3ffc8145ecc9	GEN	EQUITY	USD	b985fd08-deef-41d3-b892-1fd966598715	t
44d9f367-8600-480f-9fd8-ed31e8f25053	258bd190-fdf8-4958-8fab-fe6ca772615b	GERS	EQUITY	USD	fb966a36-e3a2-4fa7-9565-2433e91a163a	t
ae2ae41f-3066-4c33-9f84-12aabc90d8d0	78229f55-a5e7-4d56-80ad-b42a2d22304d	GEV	EQUITY	USD	b55895f3-6f43-43d5-87d6-10179d4bb87c	t
80cd1551-a97f-4beb-80fc-12057f8efba6	258bd190-fdf8-4958-8fab-fe6ca772615b	GFTRF	EQUITY	USD	6f84c28f-1310-4aa5-9b6b-5f967ea7dd2b	t
670d01e4-3469-4531-a61c-ed8c19dce146	258bd190-fdf8-4958-8fab-fe6ca772615b	GIPIF	EQUITY	USD	bd50a9b5-0980-4d88-83d5-2b4b3b2647f1	t
cb5bfbde-9e80-4c64-9225-3348011f8c4b	78229f55-a5e7-4d56-80ad-b42a2d22304d	GIS	EQUITY	USD	ea7a8109-57b4-404a-8421-75353a8a51a9	t
63f6d173-ccd9-47c4-a861-009aac201b5a	78229f55-a5e7-4d56-80ad-b42a2d22304d	GL	EQUITY	USD	ec5a5bd7-73b8-4a74-b0c5-3ee281f596b3	t
e8249bf1-3b89-4391-9dad-4ed988ae5a24	78229f55-a5e7-4d56-80ad-b42a2d22304d	GLW	EQUITY	USD	affd3149-4f3e-4e81-b163-fa5e70cf8fb4	t
77dd8c73-eded-4fe6-9fb3-5782394f7da7	78229f55-a5e7-4d56-80ad-b42a2d22304d	GM	EQUITY	USD	fdb59d11-741d-42fc-813e-587514448f4c	t
cfd50dd8-2302-4779-be64-0f3fb2e919fe	a6ad5c71-c962-4662-9a77-f56585b60e82	GMALY	EQUITY	USD	73bc3953-8322-444b-8865-102d3d9860b9	t
a9d8affa-d597-46b9-ab30-f48fbaf5494f	258bd190-fdf8-4958-8fab-fe6ca772615b	GMTH	EQUITY	USD	172c2915-a9e1-4121-8db0-fb932797f18f	t
023ea0d8-7e19-4cf2-9d80-72882eb0de14	258bd190-fdf8-4958-8fab-fe6ca772615b	GMVDF	EQUITY	USD	8dabe504-a057-48bc-8311-ed65959ca715	t
bc23b190-8277-44cd-a2d8-8ed012570d21	2d45ddda-336b-420b-9e1b-3f16fcd571f8	GNPX	EQUITY	USD	f201ea98-8f47-41f3-b075-fc5992e1c167	t
cd569563-5419-4664-957f-a50ceb5355ea	78229f55-a5e7-4d56-80ad-b42a2d22304d	GNRC	EQUITY	USD	15cd4f3e-e045-4086-a8a3-c40cc681caf2	t
1a170d8f-061c-4b93-abbf-7999275888f6	78229f55-a5e7-4d56-80ad-b42a2d22304d	GOLD	EQUITY	USD	6fca291c-c4c5-491e-87e6-a21c052eb225	t
8bfbe496-30ea-4f33-b2c0-a9933325c7f0	128f07df-b765-42cb-9420-3ffc8145ecc9	GOO	EQUITY	USD	0600474e-bfa1-45d6-a01e-09e5467cf474	t
7a22c005-a8d7-489d-ad13-563787705c68	128f07df-b765-42cb-9420-3ffc8145ecc9	GOOG	EQUITY	USD	71e66168-028d-4354-a40f-af99d4c25f71	t
8cb4d6e9-1767-4854-806f-1a9fbcf2f868	78229f55-a5e7-4d56-80ad-b42a2d22304d	GPC	EQUITY	USD	bb48c069-b6af-4efc-8c60-5651673dfa0a	t
ea89e5c1-2e54-4a29-999f-298e06763e66	78229f55-a5e7-4d56-80ad-b42a2d22304d	GPN	EQUITY	USD	5280153e-ca30-452d-b52e-c9bc291059eb	t
a8fea4cf-da25-4411-b0d5-40cbb9010ee2	78229f55-a5e7-4d56-80ad-b42a2d22304d	GRMN	EQUITY	USD	5e80d824-a90c-45ad-9cc9-5c190af4eb8e	t
52cd2451-9009-448e-89e4-47b8cf0a309b	78229f55-a5e7-4d56-80ad-b42a2d22304d	GS	EQUITY	USD	bb51cc70-83bf-452b-89b3-3dc251cb638e	t
114a1445-8c19-4aac-baf6-91b039458210	128f07df-b765-42cb-9420-3ffc8145ecc9	GSHD	EQUITY	USD	4e8e3e6a-6ab3-4b61-9a39-7931c186b029	t
1f77b937-68aa-4f88-8612-d35b56a12f9f	d0e72bda-a80b-4248-8822-8282d3b87d08	GSRF	EQUITY	USD	41d460b1-07ce-4b54-8934-5bccefc61a92	t
4476d302-2576-453e-8316-5d3bd67961d7	2d45ddda-336b-420b-9e1b-3f16fcd571f8	GTBP	EQUITY	USD	9e0c81d4-5177-44e2-9dc3-3fb5eb7dcdc0	t
21545cf9-24d9-40f6-94f2-bb03c5ab0d5c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	GTIM	EQUITY	USD	d1c29a2a-55d8-472c-8f49-53588de9d41d	t
2db77cc1-57aa-4694-818b-ae3621432793	a6ad5c71-c962-4662-9a77-f56585b60e82	GTPS	EQUITY	USD	875f2456-0b63-497f-a38a-73394bc7d278	t
f6459a78-ce57-4f5a-b3d8-496c03ed5f24	2d45ddda-336b-420b-9e1b-3f16fcd571f8	GURE	EQUITY	USD	a32e9f29-f109-4417-b5c2-f3e019fdb2bc	t
5ddd5bc5-e1f7-4d84-b5be-d6a4668244c6	258bd190-fdf8-4958-8fab-fe6ca772615b	GURNF	EQUITY	USD	8417ab19-7268-43bb-940a-fda177927b2c	t
6d11d0e7-dfc9-4b35-9bd8-ff12034a91ab	78229f55-a5e7-4d56-80ad-b42a2d22304d	GWW	EQUITY	USD	900e6ec5-beb6-4bf8-951a-4046ac3809be	t
6bf2ded9-903c-4642-b1b0-e2455309ef2e	78229f55-a5e7-4d56-80ad-b42a2d22304d	HAL	EQUITY	USD	43b30ec5-1582-45da-bf40-8e46b2a05d63	t
a58c695f-b4f7-40cb-930d-9949047224b5	128f07df-b765-42cb-9420-3ffc8145ecc9	HAS	EQUITY	USD	3abe7106-04fe-47d0-8b74-6eb371cd53ed	t
62e21d2e-cb3f-4752-bf39-d20f0dff4f15	128f07df-b765-42cb-9420-3ffc8145ecc9	HBAN	EQUITY	USD	c746dc2a-5cb7-4ed7-bc44-c0d7b40b8e98	t
590eee1f-04c8-45ed-bbb6-f6610039983c	128f07df-b765-42cb-9420-3ffc8145ecc9	HBCP	EQUITY	USD	c3f76c87-d5ba-4e57-b5e4-550389bb779a	t
1c7c305e-ae6f-49f8-8812-fa81a65f73f1	128f07df-b765-42cb-9420-3ffc8145ecc9	HBNC	EQUITY	USD	7d305d99-7aff-4661-9357-deb718f6bd2e	t
c41ad777-3439-4aae-9500-f10fb1b87e5d	78229f55-a5e7-4d56-80ad-b42a2d22304d	HCA	EQUITY	USD	236c6819-3496-4cbc-b8fc-a77b461dcaf2	t
2bd5b8d7-fdcd-438d-800d-0beab245aa51	a6ad5c71-c962-4662-9a77-f56585b60e82	HCGI	EQUITY	USD	c9ecbf0a-1ca7-4673-87c1-ec919521d366	t
62b4d11c-6c04-44f3-a06b-4bba72ef3532	78229f55-a5e7-4d56-80ad-b42a2d22304d	HD	EQUITY	USD	6453c361-a435-4896-859c-14e46197ce44	t
0ac47e57-6b60-4e82-b626-2642747c5a96	2d45ddda-336b-420b-9e1b-3f16fcd571f8	HDRNW	EQUITY	USD	a97fe92f-05dc-4f4b-9b6a-a32bb6c0577e	t
0963f8ca-8d40-4c6e-855f-bc08c27f86bd	258bd190-fdf8-4958-8fab-fe6ca772615b	HDVXF	EQUITY	USD	4bc1b172-8c9d-429f-9a7f-3c58c59fad18	t
49f5f573-3629-4325-a6c6-f3bf3b73f6d1	78229f55-a5e7-4d56-80ad-b42a2d22304d	HIG	EQUITY	USD	7688b666-8606-4965-96da-747cc52f50a0	t
a48c48fe-36bb-40ce-b5db-7588c244629a	78229f55-a5e7-4d56-80ad-b42a2d22304d	HII	EQUITY	USD	e169b331-0d71-4513-91e0-80f44be717b9	t
815c669b-14ac-43cf-803a-b1ed4e174859	258bd190-fdf8-4958-8fab-fe6ca772615b	HLDCY	EQUITY	USD	e15ee3df-3b07-4b8b-891f-23b7595f0353	t
aa823c7f-8ee7-4728-9f67-8e6cdc4988b2	128f07df-b765-42cb-9420-3ffc8145ecc9	HLNE	EQUITY	USD	cb33229d-ccbe-4311-8e32-76c3e2672407	t
cad376ce-7617-4b7b-80c4-5c512f76a2dc	78229f55-a5e7-4d56-80ad-b42a2d22304d	HLT	EQUITY	USD	5ef7b1b3-5c0b-4d63-bda6-d480d53f2a9f	t
8680cba5-6d5f-4189-bf64-e2b36b0b56ae	258bd190-fdf8-4958-8fab-fe6ca772615b	HNHCF	EQUITY	USD	1fa325e3-24e8-4bc2-8552-a493be278b08	t
40c37b5c-5344-4ddc-832f-fe2032ce0d92	128f07df-b765-42cb-9420-3ffc8145ecc9	HON	EQUITY	USD	e6ae33cc-c3fc-45e5-b57b-5eee6a11dda0	t
9eaf1ae7-9f37-4ee7-951c-536610f7828e	128f07df-b765-42cb-9420-3ffc8145ecc9	HONA	EQUITY	USD	28acceea-61ed-474e-88da-d8503f672034	t
52acac62-2ac6-4c96-91ad-6bc69b28532e	128f07df-b765-42cb-9420-3ffc8145ecc9	HOOD	EQUITY	USD	df8ae690-bf70-4e16-98e2-7060877bc8c8	t
d46ef99b-ce65-4aa6-8a33-48359eae3f21	78229f55-a5e7-4d56-80ad-b42a2d22304d	HPE	EQUITY	USD	0eceb6b7-a7af-45a8-ba91-874924e9b11e	t
39c43d6f-97d8-483c-8a1f-544d8108bc5a	258bd190-fdf8-4958-8fab-fe6ca772615b	HPHTF	EQUITY	USD	882edd6f-9f79-4e1f-a55c-eec5f223f346	t
b91809a2-69cb-445a-9cd5-76587e6dfbe3	258bd190-fdf8-4958-8fab-fe6ca772615b	HPHTY	EQUITY	USD	882edd6f-9f79-4e1f-a55c-eec5f223f346	t
93de0b9e-9a00-4c69-b20b-aa68e543e2de	78229f55-a5e7-4d56-80ad-b42a2d22304d	HPQ	EQUITY	USD	d83b4599-d42d-43ff-8afb-8cfc65fb48bb	t
2380b961-b543-4808-b491-150cbd5a0c60	78229f55-a5e7-4d56-80ad-b42a2d22304d	HRL	EQUITY	USD	bb81a6e3-3a83-4c5f-b7cc-9390d9945f2b	t
36148cf4-2d4d-413a-8e7e-89803099cf8e	258bd190-fdf8-4958-8fab-fe6ca772615b	HSFI	EQUITY	USD	04af1e39-5f57-4f99-a784-a6694218fa50	t
0d02cc12-51e1-4831-a3eb-0c89461f89f1	258bd190-fdf8-4958-8fab-fe6ca772615b	HSHZY	EQUITY	USD	daae6cb2-f3d2-4e0a-abbd-887c545cb472	t
7d3713a9-3561-41f1-8262-4275833bf479	128f07df-b765-42cb-9420-3ffc8145ecc9	HSIC	EQUITY	USD	e41e0768-ef36-42d7-8724-f48eef8571fe	t
f0d14675-091b-41cf-af49-89cc6233a627	128f07df-b765-42cb-9420-3ffc8145ecc9	HST	EQUITY	USD	1375eda3-5463-4c16-b9d6-76aaabd6c009	t
08593353-135d-4cbf-8026-464958805301	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	HSTA	EQUITY	USD	1f94840b-ac27-4d7a-8ab0-c5511d08893e	t
06921a7e-92ca-4cad-8389-10f88e2eea0b	78229f55-a5e7-4d56-80ad-b42a2d22304d	HSY	EQUITY	USD	d9fb7c62-1957-4445-8e2c-6fbbd74ee2f9	t
f2cf9148-35b7-44f0-af23-dd72b09367ad	78229f55-a5e7-4d56-80ad-b42a2d22304d	HTT	EQUITY	USD	779a654a-fd32-4d02-bdb5-25fb7a900790	t
6adc34b2-28c8-4ff4-a3fa-d657e584265a	78229f55-a5e7-4d56-80ad-b42a2d22304d	HUBB	EQUITY	USD	1c5d3d32-bddb-4bd8-baeb-a18b0ded873a	t
5fba4fa1-d0cb-4d54-9a3d-00ce9308f7d6	78229f55-a5e7-4d56-80ad-b42a2d22304d	HUM	EQUITY	USD	301027fa-496f-4d76-9e24-947f73a2554e	t
84b57c5a-f2c4-4ca8-9afb-a8ed66af1e3e	258bd190-fdf8-4958-8fab-fe6ca772615b	HUPHY	EQUITY	USD	872264fa-47e8-4812-9ce7-f5807cd6d8f4	t
b103be9d-e6de-4ddd-857b-022ab0b4271a	258bd190-fdf8-4958-8fab-fe6ca772615b	HWARF	EQUITY	USD	6675c63c-b8ff-404f-a875-6d485f775e22	t
fea31a07-e6c0-48fc-bcd8-22d86c486865	78229f55-a5e7-4d56-80ad-b42a2d22304d	HWM	EQUITY	USD	158a6586-ecb8-4c2e-bb6a-2878588ad4cf	t
b7c7b334-8e08-4d1d-b9ac-2673054ab1cd	258bd190-fdf8-4958-8fab-fe6ca772615b	HXPN	EQUITY	USD	e5f909ed-eb6e-491e-9dec-574694727a78	t
46ab93bc-824e-4daf-8d47-119da5f494da	78229f55-a5e7-4d56-80ad-b42a2d22304d	HYAC	EQUITY	USD	a5fd68c7-80e8-42bc-aff2-34376caa8b70	t
9c737b8f-2d6c-4527-a397-32637d8af462	128f07df-b765-42cb-9420-3ffc8145ecc9	IA	EQUITY	USD	d4255628-146f-4df1-a81f-f826a6679f9d	t
56ce007e-61a7-4133-b169-5529cef6586d	258bd190-fdf8-4958-8fab-fe6ca772615b	IAUGF	EQUITY	USD	4e62f124-5409-4b7c-976d-8eeb87511908	t
0b1a6325-e024-4635-98ca-110a546eab3e	128f07df-b765-42cb-9420-3ffc8145ecc9	IB	EQUITY	USD	8025177f-3a77-4e8d-8c60-b914447d374a	t
61bdd0d4-e820-4f9c-a24f-0b6ed4d9b467	128f07df-b765-42cb-9420-3ffc8145ecc9	IBKR	EQUITY	USD	ffd80a56-e4f4-49de-88d4-d278b679588b	t
7738572d-3440-43da-93e6-0744c9f66a6b	78229f55-a5e7-4d56-80ad-b42a2d22304d	IBM	EQUITY	USD	aa464059-0b2d-4b4b-a564-9bcdb4d6a5f1	t
fe721f28-da66-47c5-a5e0-b79138330659	258bd190-fdf8-4958-8fab-fe6ca772615b	IBSS	EQUITY	USD	6c86fd7e-41a4-4075-bd49-91aa8c50a036	t
3ea3eeeb-aae9-4782-a936-9ae4d7f3203e	258bd190-fdf8-4958-8fab-fe6ca772615b	ICABY	EQUITY	USD	e28cb159-ef24-48e0-883d-9de61f1c4c89	t
a25b64ec-6204-4a01-bbeb-7848e4681e8a	78229f55-a5e7-4d56-80ad-b42a2d22304d	ICE	EQUITY	USD	0c7610ef-7b20-47ee-bf17-a9e20855ced5	t
a54ffd76-bfdd-4f40-ab3c-ae4087bdbf82	2d45ddda-336b-420b-9e1b-3f16fcd571f8	ICG	EQUITY	USD	1067809a-8c7a-4b96-9de2-0e1d049f477a	t
8d655651-50fb-45aa-8266-0ae4d16c40d2	128f07df-b765-42cb-9420-3ffc8145ecc9	IDCC	EQUITY	USD	308b8bbe-b06d-47c9-867a-e41ab1eb2097	t
6fbe9e9a-8475-4b64-901d-99e741bee4cf	258bd190-fdf8-4958-8fab-fe6ca772615b	IDPUF	EQUITY	USD	e5329ad6-35ec-4205-ae6a-4406f70afd53	t
209eb87c-bce2-4c37-b426-6e1c95535b50	128f07df-b765-42cb-9420-3ffc8145ecc9	IDXX	EQUITY	USD	bbd59dfb-5cd8-474b-8600-4c648b7ed206	t
2090d977-2900-4457-9ba0-087b8339315d	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	IE	EQUITY	USD	528344ec-c070-4511-894b-d2bf7c56e101	t
7da140ff-79cc-447d-82a9-1ec4d4143e03	78229f55-a5e7-4d56-80ad-b42a2d22304d	IEX	EQUITY	USD	7cab967b-75fe-41d6-b7e9-69961c766545	t
871aa6af-8f6f-4c88-af66-6dbb8766b534	78229f55-a5e7-4d56-80ad-b42a2d22304d	IFF	EQUITY	USD	260a5f6d-e865-46b0-abf0-0ffb6baa33cf	t
0dd2ab89-a3da-49fb-819e-0885f14195bd	a6ad5c71-c962-4662-9a77-f56585b60e82	IFXY	EQUITY	USD	8dadb12c-0975-4ce4-b634-2b0fe986b74a	t
d1dd7f22-8b9a-4bdc-9883-ddf5d8d7827c	258bd190-fdf8-4958-8fab-fe6ca772615b	IGNE	EQUITY	USD	450ad3d7-57f6-46af-8d41-96a2bff14139	t
d218ff03-9bdf-41c4-9473-41aa629cc9b2	78229f55-a5e7-4d56-80ad-b42a2d22304d	IHS	EQUITY	USD	a3c61a4e-a77b-4a50-86b5-0d80a797f796	t
b643433d-2d7a-432b-a133-6d9e83bbd562	258bd190-fdf8-4958-8fab-fe6ca772615b	IMPJY	EQUITY	USD	3f405325-7d06-496e-92d0-6ba9bd0bee87	t
588ff641-9a39-4332-83b2-70db43ae5741	128f07df-b765-42cb-9420-3ffc8145ecc9	INCY	EQUITY	USD	a3404513-45db-4cca-b442-d4dd9a248cc0	t
064313c9-4de8-450e-a2ab-f5964f33320a	78229f55-a5e7-4d56-80ad-b42a2d22304d	INFY	EQUITY	USD	fd473249-4865-4773-bac2-c7440070da4c	t
0dd82401-64c0-4022-88e9-8c10607dd8fa	128f07df-b765-42cb-9420-3ffc8145ecc9	INTA	EQUITY	USD	41d7ff6f-c241-4de0-8951-bc12d8e5e67a	t
ca92f980-df5f-4614-9411-3e0482b2c2d2	78229f55-a5e7-4d56-80ad-b42a2d22304d	INVH	EQUITY	USD	93103e61-903f-4e48-9d07-8a7c1945b331	t
0dfaf590-609a-41f2-9dc8-e734d18eabd0	78229f55-a5e7-4d56-80ad-b42a2d22304d	IONQ	EQUITY	USD	f0fe3c13-c47a-4af7-bc00-06179388b0e8	t
379685a2-e62e-4670-9f3b-778ad7a0dce2	78229f55-a5e7-4d56-80ad-b42a2d22304d	IP	EQUITY	USD	71777f5a-ab9e-4ee1-a4fe-cec44a7a36fd	t
ac7d3987-2d92-4f08-85e9-f80def9128f9	258bd190-fdf8-4958-8fab-fe6ca772615b	IPGLF	EQUITY	USD	52bd6fd0-4e39-4fed-9f34-41ed7535387d	t
5e136392-0110-40d5-8d1f-e662e923c511	258bd190-fdf8-4958-8fab-fe6ca772615b	IPGYY	EQUITY	USD	52bd6fd0-4e39-4fed-9f34-41ed7535387d	t
51289685-9b34-460c-9048-76e12765a673	78229f55-a5e7-4d56-80ad-b42a2d22304d	IQV	EQUITY	USD	7aa5163b-676a-42be-9c45-a2e30e59860e	t
c5261534-2375-4d2e-932f-89f52db76bba	78229f55-a5e7-4d56-80ad-b42a2d22304d	IR	EQUITY	USD	9bf71f18-63a9-4202-9da4-616978051866	t
9bbdc1d3-df0f-48dc-b94c-51093c42d574	258bd190-fdf8-4958-8fab-fe6ca772615b	IREMF	EQUITY	USD	99982179-cb63-4bfc-9814-7dcf94dc185d	t
90f194c6-44f9-48a7-8420-600a0979b66b	78229f55-a5e7-4d56-80ad-b42a2d22304d	IRM	EQUITY	USD	a1226419-dadf-4744-adcf-445533ef1451	t
198bf7a9-d29a-4c90-83a6-d6bb8137ddc7	258bd190-fdf8-4958-8fab-fe6ca772615b	IRSIF	EQUITY	USD	e9eabecf-cb20-4910-b35d-8f39dcb8de74	t
318e05be-7caa-401e-87c8-96af39efde04	258bd190-fdf8-4958-8fab-fe6ca772615b	ISHXF	EQUITY	USD	abcf9ea5-7b8c-4ee2-976c-dc1227ca9201	t
7e3fa979-861e-4333-bbb1-efb615c82e90	d0e72bda-a80b-4248-8822-8282d3b87d08	ISNRU	EQUITY	USD	357b6c1f-e0fb-4878-8598-d15ee7f4aa34	t
81f50ead-3317-4734-9901-1b4eee86f9a5	128f07df-b765-42cb-9420-3ffc8145ecc9	ISRG	EQUITY	USD	7d4133ff-c4fd-4794-b28c-beb337ccd69c	t
46bfeeac-3117-44ae-a16f-5f2928f879b9	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	ISRJF	EQUITY	USD	4b77e064-412a-4941-bcc5-d24800fc8cd4	t
165990ed-0d3f-48e3-9e28-2fc3618ceb89	78229f55-a5e7-4d56-80ad-b42a2d22304d	IT	EQUITY	USD	0abcfd4c-481d-4934-862a-3e22e3abb1f1	t
071cd12a-d137-4481-888c-917b6bac4984	a6ad5c71-c962-4662-9a77-f56585b60e82	ITEX	EQUITY	USD	31efc281-dad9-4c8e-ab53-4b2b718b1c2e	t
7246120c-f839-4332-a9ef-76bfde9c4151	d0e72bda-a80b-4248-8822-8282d3b87d08	ITHAW	EQUITY	USD	2dcab269-8c29-4a52-8acd-f75538e6b043	t
b367e8d4-23e2-4f9c-ae24-a9d6218ad1f7	258bd190-fdf8-4958-8fab-fe6ca772615b	ITMIF	EQUITY	USD	bcadcaee-412e-41c6-a4f3-4215e33e5ba4	t
972076fa-24d4-4e2a-b3bb-7f67996b582f	78229f55-a5e7-4d56-80ad-b42a2d22304d	ITW	EQUITY	USD	c95be051-3c14-427a-9fd2-e8a782444ee1	t
4ecc8a73-7f78-4fd5-ab89-8df9f1fe9343	258bd190-fdf8-4958-8fab-fe6ca772615b	IVCBF	EQUITY	USD	870ace25-650d-49ec-ad5e-efcfbda1dcf0	t
27ecb22f-3bfc-4e06-bbb1-f8d569809391	258bd190-fdf8-4958-8fab-fe6ca772615b	IVIXF	EQUITY	USD	808b044e-7de4-485a-be84-92a22e7930c7	t
3d03ff6f-03d5-4640-b0eb-fc026821438f	78229f55-a5e7-4d56-80ad-b42a2d22304d	IVZ	EQUITY	USD	5c04f538-b357-4cdc-946c-a09b4ee20e27	t
f70e5d9e-26e4-4dd1-ab74-6343c60075c6	78229f55-a5e7-4d56-80ad-b42a2d22304d	J	EQUITY	USD	b6840bf3-9d66-4169-9409-7a879c544836	t
9d5cf10c-edd7-476e-8ac0-2bc536e8e693	128f07df-b765-42cb-9420-3ffc8145ecc9	JBHT	EQUITY	USD	58db2230-d1d9-4091-8137-2f0452a39fc2	t
216936bb-2583-4736-9296-cf4fe7304806	78229f55-a5e7-4d56-80ad-b42a2d22304d	JBK	EQUITY	USD	a1f52c59-60b1-4c2e-ad3d-cd08c7aa6e5f	t
334b085e-4989-44f6-a92f-87b28d41c528	78229f55-a5e7-4d56-80ad-b42a2d22304d	JBL	EQUITY	USD	e68abccd-f7f8-4620-b04e-7c051745ad5c	t
2f50227f-da21-4cde-842c-9a4c077b1acd	128f07df-b765-42cb-9420-3ffc8145ecc9	JBLU	EQUITY	USD	dd762cb8-7b4e-4a7e-a020-708021313c54	t
1b8e4fbf-5894-4b8e-927a-7f904d918072	78229f55-a5e7-4d56-80ad-b42a2d22304d	JCI	EQUITY	USD	e80e2698-9691-4e76-984b-d6abc8110fb4	t
8e8ee912-ca9c-4342-8ef8-6e7fb1c8fbc9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	JEM	EQUITY	USD	1c68ecf2-38fd-461b-9025-a9a0cb471888	t
b0a3e2e5-a01a-44fc-9351-97ed330801e7	128f07df-b765-42cb-9420-3ffc8145ecc9	JKHY	EQUITY	USD	63d98d9b-ac2a-4b28-ae61-2c3e036d85de	t
3432b964-611a-4e1b-85b0-5d48dadd09e1	258bd190-fdf8-4958-8fab-fe6ca772615b	JNHMF	EQUITY	USD	3dac5782-01e7-43ac-9027-5c4eb30cad75	t
41cf82ec-7bff-49e9-93ba-bff7ba36d1d2	78229f55-a5e7-4d56-80ad-b42a2d22304d	JNJ	EQUITY	USD	8e1db566-7a2f-4046-b1b9-af0bf29bc0a5	t
2c3d8cd7-6350-426a-aae8-1990c22b10aa	128f07df-b765-42cb-9420-3ffc8145ecc9	JPL	EQUITY	USD	a9f10f3d-18da-4639-975c-d2b74a69fdca	t
4bf05a6d-89f4-4f59-98c0-d2310cc20bb6	78229f55-a5e7-4d56-80ad-b42a2d22304d	JPM	EQUITY	USD	07755ed5-0091-454d-bdf8-9d4b3e15abce	t
ce492f08-419b-4f45-af8f-120d9017e9d2	258bd190-fdf8-4958-8fab-fe6ca772615b	JPPIF	EQUITY	USD	d971426b-3907-4b60-bc08-dab8dd629d0e	t
b56e8ce9-9ec6-4273-94f6-c09cd8c4638c	258bd190-fdf8-4958-8fab-fe6ca772615b	JUKCF	EQUITY	USD	728e8d77-c1bd-4495-9d40-2a8fcb89cb4c	t
887a633e-3b3e-4190-8c96-e58173ea5cc3	258bd190-fdf8-4958-8fab-fe6ca772615b	KAEPY	EQUITY	USD	b48c82e2-7407-4f52-b23b-44bc9c171b83	t
1f0fec95-252d-48de-a674-91704af253d0	128f07df-b765-42cb-9420-3ffc8145ecc9	KDP	EQUITY	USD	818b7918-5bdc-499a-b79f-55feac276544	t
5ea61b56-a4d3-4bad-b889-e7b36b52bef9	78229f55-a5e7-4d56-80ad-b42a2d22304d	KEY	EQUITY	USD	8a2de175-3fd5-449b-aaca-eb3ed5ae13b1	t
6b19e039-e27d-4af5-b514-eec37deacbb8	78229f55-a5e7-4d56-80ad-b42a2d22304d	KEYS	EQUITY	USD	8773a9b6-9547-4317-9a40-edbc739b925f	t
6ef292be-39da-4212-9b72-21e94e9af934	78229f55-a5e7-4d56-80ad-b42a2d22304d	KHC	EQUITY	USD	6b57240b-f3fb-49ff-b118-52a4e2c32b3c	t
cdfd3933-2ff1-4fa4-ac04-b8559a009a35	78229f55-a5e7-4d56-80ad-b42a2d22304d	KIM	EQUITY	USD	439bf650-1bfe-40d0-9904-eccfe50a15c9	t
2dba0eaa-4843-456d-aad9-5252dcce4a24	78229f55-a5e7-4d56-80ad-b42a2d22304d	KKR	EQUITY	USD	5595a1ad-6749-46d7-b25b-6da01c8af12a	t
9542ef03-e070-45f6-bc49-58343d562195	128f07df-b765-42cb-9420-3ffc8145ecc9	KMB	EQUITY	USD	e8d98713-4295-4316-b0a9-d90d4c1158ff	t
cf414ce3-0e61-4137-85cc-e37e87bd1050	78229f55-a5e7-4d56-80ad-b42a2d22304d	KMI	EQUITY	USD	93968a73-d2f1-4e6d-ab14-966c10523172	t
21cafdc5-d0d2-4de5-bc48-0258c094fc17	78229f55-a5e7-4d56-80ad-b42a2d22304d	KO	EQUITY	USD	37662d5e-81da-46f8-9969-5f49fb6bb12f	t
c220c23c-cee5-4482-adbc-24d8284553ce	258bd190-fdf8-4958-8fab-fe6ca772615b	KOLR	EQUITY	USD	4d2b4a4d-44d6-4738-a7f0-979642101401	t
4ba598e2-9275-4dba-aa74-883b3401c06e	db939731-a169-4b75-b7e3-c5f65b75881a	KPLUY	EQUITY	USD	e77ae51d-c94d-4ebf-8cc8-f260a97f1fd8	t
47c36748-fa80-4391-98a3-3588630a7331	78229f55-a5e7-4d56-80ad-b42a2d22304d	KR	EQUITY	USD	f73fef0d-9839-451c-8d3a-9d32de2c2a14	t
3a880993-711e-4f5e-b855-ccb0fb6a2cc8	78229f55-a5e7-4d56-80ad-b42a2d22304d	KVUE	EQUITY	USD	f0f3d1bf-1bb7-487d-92a1-16bdbedfd447	t
31a371f9-fd28-4129-ba8a-96440ea3de88	78229f55-a5e7-4d56-80ad-b42a2d22304d	L	EQUITY	USD	44eeba93-c1ef-4dd1-8bed-2af6496e5681	t
cd1dfd30-74bf-47b1-96c7-f8d31098e41c	78229f55-a5e7-4d56-80ad-b42a2d22304d	LDOS	EQUITY	USD	92230392-2dae-4a06-a128-c77b5a150b05	t
b23e36be-4aef-4da0-9a94-c34a0bd67e33	78229f55-a5e7-4d56-80ad-b42a2d22304d	LEN	EQUITY	USD	887fa841-66ea-4396-a11e-c8a787618417	t
1d53a0bf-9a74-4aaf-a4af-f1fe7354ea09	d0e72bda-a80b-4248-8822-8282d3b87d08	LFAC	EQUITY	USD	aba32e1b-827f-4306-a53a-b6b93e15d992	t
e429b522-46f9-4ae7-a2dc-b12bd9737a6f	2d45ddda-336b-420b-9e1b-3f16fcd571f8	LGHL	EQUITY	USD	5ea953cd-4561-4d3c-ad0e-54766fa121c3	t
e4a108d8-3ac2-41e6-82f3-7940dee9ad9e	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	LGPS	EQUITY	USD	cb17ce1d-32e0-40bb-b795-327df01905d1	t
eaa41c4a-8d1f-4f93-baed-f095e4614b8f	78229f55-a5e7-4d56-80ad-b42a2d22304d	LH	EQUITY	USD	86e86cc1-9ae5-4d25-8368-ee093ecaccfc	t
53a0da00-3785-45d3-857f-e5125c1185a8	78229f55-a5e7-4d56-80ad-b42a2d22304d	LHX	EQUITY	USD	7aefd6f9-3c9e-4bda-8cff-a13ea1136eff	t
27de6925-a694-4df7-9e63-e0d74032735e	78229f55-a5e7-4d56-80ad-b42a2d22304d	LII	EQUITY	USD	dced6b26-0865-4ee5-91f3-b282ec611173	t
909b3538-873a-4139-8177-03785803bc4d	128f07df-b765-42cb-9420-3ffc8145ecc9	LIN	EQUITY	USD	bc514b26-2479-4b94-b8dd-2beeba9a4c9a	t
e7d021d8-37d1-439e-8e59-f375522bad23	258bd190-fdf8-4958-8fab-fe6ca772615b	LINRF	EQUITY	USD	5b08e2c5-8c05-4479-adba-63f30cf2f61a	t
7a1e0c5e-83fa-47f5-ab4b-dc0d7d6910a5	128f07df-b765-42cb-9420-3ffc8145ecc9	LITE	EQUITY	USD	4e16c5e2-6e7c-49fc-96e4-2c6e8629a074	t
42a5eb07-2856-4325-a5ba-aea91237492c	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	LLKKF	EQUITY	USD	ccc5dd8b-2a44-4b5d-8fd9-5e3fcfa9eb5d	t
e4cb097d-78a6-4764-9097-3e1e63f382ee	78229f55-a5e7-4d56-80ad-b42a2d22304d	LLY	EQUITY	USD	8c671989-554b-4cf4-809e-f99ce72a3676	t
15fe8e71-79e1-4f07-b415-fdfa98699ce1	78229f55-a5e7-4d56-80ad-b42a2d22304d	LMT	EQUITY	USD	267bf01b-60a5-41d1-a3dc-a7004d51d083	t
baa54d19-9aec-455a-92bb-a075638e1caa	a6ad5c71-c962-4662-9a77-f56585b60e82	LNMG	EQUITY	USD	8ac0811d-6f3e-4865-bf54-14379935612d	t
f12cb9e0-38cf-4156-b781-f1092306e5eb	128f07df-b765-42cb-9420-3ffc8145ecc9	LNT	EQUITY	USD	6d72db92-8c9b-4038-a4c5-e2136f902246	t
853b9a44-3eaa-49a6-935c-288d98c9809e	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	LOBEF	EQUITY	USD	78e6274a-a9d7-4ff0-8da4-712f76f1aff7	t
0bb1a914-7c79-4625-91b3-d6d3b21db679	258bd190-fdf8-4958-8fab-fe6ca772615b	LOMEF	EQUITY	USD	b4a2f11d-9aec-4e43-a631-3fad7b56f816	t
decef4d4-d92b-4c5b-994d-130140b8f9f5	2d45ddda-336b-420b-9e1b-3f16fcd571f8	LONA	EQUITY	USD	b6042754-405b-44b8-a0e3-3607f00a0d10	t
525819c0-b5be-4813-8330-1f7f68184ae3	78229f55-a5e7-4d56-80ad-b42a2d22304d	LOW	EQUITY	USD	4d3a1341-f785-402c-ac54-d49fad8b8f73	t
90300e22-44ea-41ab-8325-0cc925081a1d	78229f55-a5e7-4d56-80ad-b42a2d22304d	LUV	EQUITY	USD	202d46f4-12ec-47b8-bd1a-85c96fd61bcc	t
7f251442-54e1-43b0-bf78-5b5afe148eff	78229f55-a5e7-4d56-80ad-b42a2d22304d	LVS	EQUITY	USD	8c597efb-870d-4613-bf7b-7e39510cd055	t
f2dce186-015a-45ca-be6e-15deef44076c	78229f55-a5e7-4d56-80ad-b42a2d22304d	LYB	EQUITY	USD	c83ce0d5-f4c0-4b05-8842-6e446e155550	t
ec25210a-94c6-4374-b3d6-a801821a7180	128f07df-b765-42cb-9420-3ffc8145ecc9	LYCA	EQUITY	USD	031d58d2-9f91-4c12-981c-8bde930bf7c5	t
0bbb9fcd-d5d3-4d52-9b79-df6c024f7f61	128f07df-b765-42cb-9420-3ffc8145ecc9	LYTS	EQUITY	USD	2b88784c-658b-4ed0-9f14-9a59604c229d	t
f73343c2-82f7-4c52-96cc-49c2de3a5495	78229f55-a5e7-4d56-80ad-b42a2d22304d	LYV	EQUITY	USD	eb41a7b5-800c-44a2-bb75-2f2790a4e5cb	t
f549d4c6-18e7-428e-98f3-70ba37a56e93	78229f55-a5e7-4d56-80ad-b42a2d22304d	M	EQUITY	USD	7e8ce713-a3d8-4800-a6c8-ff922f85ae4e	t
06869bf4-1887-4941-acd8-582f5165ae1a	78229f55-a5e7-4d56-80ad-b42a2d22304d	MA	EQUITY	USD	ace4746c-c8a8-4da8-9ac7-51c240043723	t
37a3d646-0d48-4896-b49a-5ef8893a2027	78229f55-a5e7-4d56-80ad-b42a2d22304d	MAA	EQUITY	USD	fb080fc5-2288-4d50-b414-84d2f9e63602	t
5abeb6df-7a26-4188-ab3f-57448cc05f17	78229f55-a5e7-4d56-80ad-b42a2d22304d	MAS	EQUITY	USD	6a71d956-d1fb-452c-93da-bccf4d131f9c	t
80cb3775-62ea-48db-8888-fbaa00a00a7c	258bd190-fdf8-4958-8fab-fe6ca772615b	MBUMY	EQUITY	USD	c45ded95-f9ce-42d7-afcb-dcf4ff065b3e	t
437d5c1c-0700-4fa0-902d-a2e57e7f067b	78229f55-a5e7-4d56-80ad-b42a2d22304d	MCD	EQUITY	USD	997bc975-67e9-41ba-b355-814836c23878	t
d671002c-058a-407b-928b-d726ae8a1f5c	128f07df-b765-42cb-9420-3ffc8145ecc9	MCHP	EQUITY	USD	9ab4400a-00ed-4830-94f5-1ffa1335537c	t
725d1e0f-6df6-411a-b091-29526a70c5fe	258bd190-fdf8-4958-8fab-fe6ca772615b	MCHVF	EQUITY	USD	919b3f14-1262-42cd-b5e2-14150a04155d	t
33c358c0-d222-48f0-8b58-c15abd5bdcfc	78229f55-a5e7-4d56-80ad-b42a2d22304d	MCK	EQUITY	USD	2830fb7a-649c-496f-ab0a-7d73d4a881b8	t
53bd0f75-ae44-4bf0-a563-753eccabe8a6	78229f55-a5e7-4d56-80ad-b42a2d22304d	MCN	EQUITY	USD	4dd14d3d-ad35-4898-862e-86e8a01097b8	t
687a416e-3d3e-4b9a-9d43-53a0f62ee40f	78229f55-a5e7-4d56-80ad-b42a2d22304d	MCO	EQUITY	USD	5c2c3b29-3bfd-4715-9f4f-b64fdf892535	t
d447f552-37bf-4630-a487-c6f2e0b9dacc	258bd190-fdf8-4958-8fab-fe6ca772615b	MDAW	EQUITY	USD	9b3e84ac-1ce1-4cb8-893e-6d8da741f3c7	t
a213d6af-654a-4e15-b6ba-a73587cb82fe	258bd190-fdf8-4958-8fab-fe6ca772615b	MDRA	EQUITY	USD	3996e55e-9e85-4bda-958f-8bdfae9d08c6	t
6da02fd6-2f35-4801-b97c-9df89f505abf	258bd190-fdf8-4958-8fab-fe6ca772615b	MDSQF	EQUITY	USD	ceeefed2-9cdf-4056-a1a0-bd7cd6675b14	t
664392c0-6c5b-437d-abe8-1437ea37b56d	78229f55-a5e7-4d56-80ad-b42a2d22304d	MDT	EQUITY	USD	f1520808-3de0-4d39-bf57-dfe734498e24	t
538d4f53-f2af-4fb7-b904-bbd82e0ab88f	78229f55-a5e7-4d56-80ad-b42a2d22304d	MEC	EQUITY	USD	be9d3365-430a-44a2-ac3e-54b89178d775	t
0bf09279-a68e-4e78-9945-464ac9993a02	128f07df-b765-42cb-9420-3ffc8145ecc9	MELI	EQUITY	USD	ea576d71-de1c-47c4-bef1-20e4d9e083f6	t
7fb5ad26-4b28-4e93-b3cf-d08fb12caeb6	78229f55-a5e7-4d56-80ad-b42a2d22304d	MET	EQUITY	USD	430e46b1-0076-424c-a6b9-c4a355cff927	t
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	128f07df-b765-42cb-9420-3ffc8145ecc9	META	EQUITY	USD	d00cfae6-3c67-4d50-8bbd-1bc17abff345	t
913a5148-cba0-4a55-b37e-840068ea8a06	78229f55-a5e7-4d56-80ad-b42a2d22304d	MFM	EQUITY	USD	a5c567d0-fa01-4784-9a5c-a198e3f4ea84	t
8369fc0e-7737-4126-9539-a4f6804c5938	78229f55-a5e7-4d56-80ad-b42a2d22304d	MGA	EQUITY	USD	d6ddf868-64a2-4363-89c3-db74197dbe34	t
61acec19-f698-4790-ae2b-27838510008d	78229f55-a5e7-4d56-80ad-b42a2d22304d	MGM	EQUITY	USD	e085fa37-fe2f-4aed-ad61-4701cdc44657	t
348e4bc3-9c07-4576-9781-3d2c0541a717	258bd190-fdf8-4958-8fab-fe6ca772615b	MITFY	EQUITY	USD	0d8f8a2d-fc4b-4341-989b-c36b01b350c1	t
95d88cde-6724-45b7-84be-96c69ab6104f	78229f55-a5e7-4d56-80ad-b42a2d22304d	MKC	EQUITY	USD	06c514fc-295b-4a2f-a3eb-12b2eaf28efb	t
f6682d59-e9cc-4523-9024-c373d4c16fe8	258bd190-fdf8-4958-8fab-fe6ca772615b	MKSEF	EQUITY	USD	36bcad2a-4e89-47ab-b1f3-52a7e0a96070	t
0fe60cfc-28f1-4385-ac69-ff3e7c44d99a	78229f55-a5e7-4d56-80ad-b42a2d22304d	MLM	EQUITY	USD	4653136c-bb6a-41ae-918c-cfcfdcd2649c	t
80a189f7-4fa0-499f-8feb-50384805ffb3	258bd190-fdf8-4958-8fab-fe6ca772615b	MLYCF	EQUITY	USD	a52ec509-6cb1-42ab-9bb9-77762cd69802	t
dddb3a4c-0bed-420d-af7c-3a2774cb1272	78229f55-a5e7-4d56-80ad-b42a2d22304d	MMM	EQUITY	USD	93c2901c-7a81-4e82-b15b-bc8879645e55	t
872cdc66-1858-43e3-a092-4b0efd02b486	258bd190-fdf8-4958-8fab-fe6ca772615b	MMSDF	EQUITY	USD	370b0856-2bca-49b9-a2fc-bfa202cd9b2b	t
3a60d1d9-99a7-4207-b501-db276d1b3024	258bd190-fdf8-4958-8fab-fe6ca772615b	MNESP	EQUITY	USD	ec3573d4-83d0-4b59-8d34-c6004c35b5a2	t
7d6866c9-765b-4bf9-a679-4e60a01510ff	db939731-a169-4b75-b7e3-c5f65b75881a	MNSAF	EQUITY	USD	8ffde561-8a42-41ca-96ca-50022fd4335a	t
bc19994b-5cc3-4c33-8767-989d909841b7	128f07df-b765-42cb-9420-3ffc8145ecc9	MNST	EQUITY	USD	04c37118-9bbe-4a8f-9366-a153010c51ba	t
045ee3fd-808d-4218-b7fe-ea8070dae3c5	78229f55-a5e7-4d56-80ad-b42a2d22304d	MO	EQUITY	USD	bfbf5a3a-2c53-4189-8705-07684e7bff91	t
f7789ab2-5088-4932-a0fa-654d1ac75920	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	MOGMF	EQUITY	USD	c350aafc-e6fe-43d7-87e6-b5e870886d27	t
c689bba4-3624-4ab8-8314-4814b74c03ac	258bd190-fdf8-4958-8fab-fe6ca772615b	MOHCY	EQUITY	USD	518c86ed-f233-4832-a5a6-d2b6651d733a	t
a47249d9-b16c-4de4-91f8-8518fbf4fd5b	78229f55-a5e7-4d56-80ad-b42a2d22304d	MOS	EQUITY	USD	779731bd-4896-42f6-8d39-156f7583e53f	t
13f34bb3-9da9-4ebb-987d-918ec1027bba	128f07df-b765-42cb-9420-3ffc8145ecc9	MPAA	EQUITY	USD	0a7d143c-2560-4fe9-ad6b-95a0a47918c2	t
79fa40fa-02b2-4118-88a2-1556a831a818	78229f55-a5e7-4d56-80ad-b42a2d22304d	MPC	EQUITY	USD	c7276dcc-6cba-495f-be03-1a9c1ee01e78	t
27453477-eeb7-43f2-a29e-c3c0d8a77416	258bd190-fdf8-4958-8fab-fe6ca772615b	MPEVF	EQUITY	USD	9973f3c6-1eae-4a15-acbd-592f4e16d0a4	t
9d7e1aa8-7c1e-459d-8efc-0ac92f246d50	128f07df-b765-42cb-9420-3ffc8145ecc9	MPWR	EQUITY	USD	63cde1a0-1000-438f-b962-a7da8d766b82	t
59faae3a-2a15-4961-b403-f5f5e6668baa	d0e72bda-a80b-4248-8822-8282d3b87d08	MRCO	EQUITY	USD	bd4ed020-bb29-40a5-b9f2-1202d62c65de	t
cf8d7ea8-d57d-4f48-9e75-46b158f488b9	78229f55-a5e7-4d56-80ad-b42a2d22304d	MRK	EQUITY	USD	66d299f9-9c8f-49a5-9367-bd35a8fc4a47	t
d22f1b12-0f17-4f7f-8d18-436f904de4eb	2d45ddda-336b-420b-9e1b-3f16fcd571f8	MRKR	EQUITY	USD	4e4d6e2c-61f0-46ad-a795-878f838464ca	t
c16bd640-c94e-4ff2-82c9-e3e70b2337da	128f07df-b765-42cb-9420-3ffc8145ecc9	MRNA	EQUITY	USD	278e23c8-d2d4-428d-98ac-95f13be7e358	t
63a20a0c-daf6-4f39-bf3d-d094d4ea09d1	78229f55-a5e7-4d56-80ad-b42a2d22304d	MRP	EQUITY	USD	dc04a3d3-ae63-4573-a9fa-60b07171cac2	t
a1cd84cd-517e-432d-a738-4d00c3008175	78229f55-a5e7-4d56-80ad-b42a2d22304d	MRSH	EQUITY	USD	2a5f8077-ca32-48b2-b105-ce84c75ea239	t
78baada5-cb86-4bb0-9ded-315ec5b9bf00	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	MRT	EQUITY	USD	bcb2f10e-e56e-423b-9b54-92445a923821	t
26f24e02-3039-443e-8572-b040f5701a72	128f07df-b765-42cb-9420-3ffc8145ecc9	MRVL	EQUITY	USD	c7bacc98-4846-4a97-9918-48658a366f91	t
47c042e4-3140-459a-a8c6-553f58173b88	78229f55-a5e7-4d56-80ad-b42a2d22304d	MS	EQUITY	USD	71d299ce-ec70-4f65-9b1b-a9b6e180427f	t
311309ac-4d92-4068-9c80-565a77b0d022	78229f55-a5e7-4d56-80ad-b42a2d22304d	MSCI	EQUITY	USD	74dd903c-6aff-4ea0-8755-57c38963f842	t
4694c79d-442c-4626-88b1-747c028ecc72	78229f55-a5e7-4d56-80ad-b42a2d22304d	MSI	EQUITY	USD	f744291b-81c0-42cf-a2a4-21d06bfc9290	t
d2e576f8-4283-4d28-8cf4-ae51b5367909	258bd190-fdf8-4958-8fab-fe6ca772615b	MTASF	EQUITY	USD	b8739c84-e16d-490d-bcb4-81f35fb36e70	t
04ee641c-b72f-4c01-ae03-a909687f4cf4	78229f55-a5e7-4d56-80ad-b42a2d22304d	MTB	EQUITY	USD	1a96070a-a54f-4acc-bd38-335191e3a7c7	t
185f341a-4621-47a4-84fa-b2548e1a9583	78229f55-a5e7-4d56-80ad-b42a2d22304d	MTD	EQUITY	USD	103a3fdc-cca9-4405-9769-e107abd82179	t
d11cdb30-d2fe-4114-9006-387048d7c092	258bd190-fdf8-4958-8fab-fe6ca772615b	MTHRF	EQUITY	USD	19a9f4b8-2cdd-4959-b091-676131dc19bb	t
541330a8-f960-42e8-b1d5-bf08c68fd6fa	128f07df-b765-42cb-9420-3ffc8145ecc9	MU	EQUITY	USD	7485b708-c702-45a6-ab2c-dee3540464f1	t
c283e746-8090-47f8-a0c6-85e1dbdd1e5d	258bd190-fdf8-4958-8fab-fe6ca772615b	MYBUF	EQUITY	USD	2b4d7d61-c427-4bdc-864e-037e8d04bc33	t
d60942c8-79df-4c1e-acc6-cf253428372b	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	NAK	EQUITY	USD	8b0b8228-0ef4-490e-b9d1-a3fdf3b290b4	t
76e8cd92-2b9c-4060-a5cf-393f793047c8	a6ad5c71-c962-4662-9a77-f56585b60e82	NAPD	EQUITY	USD	f4fb288a-ee00-4662-8acf-117b72e2110c	t
0ee8c82b-feae-40de-aa24-370a474bc5b0	258bd190-fdf8-4958-8fab-fe6ca772615b	NBKCF	EQUITY	USD	1b78b104-c7a5-4922-933e-3a487953e87d	t
afee398a-ed92-4e29-a89d-99ae734f6009	78229f55-a5e7-4d56-80ad-b42a2d22304d	NC	EQUITY	USD	e0a99714-6ce2-4595-903e-56e7a993d031	t
e231a6d7-d4de-4203-80c9-c3d4b508c2f3	2d45ddda-336b-420b-9e1b-3f16fcd571f8	NCI	EQUITY	USD	9fa5196b-abe6-4038-8a12-77d86e574e60	t
7410d7ba-75f0-4951-9ac7-ffec65b6c242	78229f55-a5e7-4d56-80ad-b42a2d22304d	NCLH	EQUITY	USD	486071c1-9f8f-4521-974b-5b4116427f31	t
67867e7c-0195-4e8d-b41b-0a31a302df0b	2d45ddda-336b-420b-9e1b-3f16fcd571f8	NCPL	EQUITY	USD	cff5e183-a8c2-4ce4-8c1a-8a590c669709	t
22806b3a-e676-4800-bce4-180206477a85	128f07df-b765-42cb-9420-3ffc8145ecc9	NDAQ	EQUITY	USD	db3db0d5-6628-4929-888c-c5df266ceaff	t
bcec94c8-7e9c-4808-a66c-803ee9dfa856	128f07df-b765-42cb-9420-3ffc8145ecc9	NDSN	EQUITY	USD	317fe3ef-7ea6-4384-828c-e166d43c3030	t
ca84da02-e2ec-4950-84ef-c6da14b31804	78229f55-a5e7-4d56-80ad-b42a2d22304d	NEE	EQUITY	USD	4ade9dbc-fec8-4f56-afc4-4d627c801b37	t
a200ddec-ecbc-4ea8-93f7-d8103a4b3e5f	78229f55-a5e7-4d56-80ad-b42a2d22304d	NEM	EQUITY	USD	88301c74-99de-4d9d-8239-419f97e16341	t
8dfb4a9d-5e0b-44b3-a013-1cbe4d24ad96	128f07df-b765-42cb-9420-3ffc8145ecc9	NFEGP	EQUITY	USD	82497e13-0a1e-4d57-bb2f-0919874fa3fd	t
0519bcb9-4309-4039-af50-ea0e75386372	128f07df-b765-42cb-9420-3ffc8145ecc9	NFLX	EQUITY	USD	3fc9e62b-a292-4f5e-a4fb-773630eb58d4	t
b97b04f3-df85-4901-b767-843a3639552b	a6ad5c71-c962-4662-9a77-f56585b60e82	NFTM	EQUITY	USD	cd933205-8c3b-44c5-a143-e6a19377ae29	t
696fc8f4-bbc8-4e5f-95b2-1804bc4c1785	a6ad5c71-c962-4662-9a77-f56585b60e82	NGCG	EQUITY	USD	479a5c2b-5a03-49b0-b704-9ada96fdc62f	t
026bc62f-dca3-4e32-914a-7ee9d123d3d3	78229f55-a5e7-4d56-80ad-b42a2d22304d	NGG	EQUITY	USD	19de08de-9288-407f-9500-20b1e193ce97	t
4cc2b64c-027e-4b34-a1b7-9116fd767303	258bd190-fdf8-4958-8fab-fe6ca772615b	NGKSY	EQUITY	USD	75941f06-79b2-4e73-9929-3adc73a029bd	t
bb16d42d-7fef-4d31-8268-bdad33292db1	78229f55-a5e7-4d56-80ad-b42a2d22304d	NI	EQUITY	USD	92aebeae-c00e-4fef-9f89-e6ff4839cc9e	t
242bb5d2-e057-49a2-a485-7c3cf32037b1	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	NIV	EQUITY	USD	4dddeac0-a96e-4719-b4c0-aeef2150113c	t
fc1da140-e80b-4aed-bf62-b666e3bd5262	78229f55-a5e7-4d56-80ad-b42a2d22304d	NKE	EQUITY	USD	47d33bab-8ebc-4485-9c5b-d4e945b3abee	t
eed98dce-f972-432d-aa39-aaca53dd394a	258bd190-fdf8-4958-8fab-fe6ca772615b	NMNZF	EQUITY	USD	7c71ce8e-fd3d-437a-aa0c-3a46f0991a95	t
df4c158b-2f57-47d9-8801-d20faa60054a	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	NMREF	EQUITY	USD	85dcb7f3-dd14-4752-8b15-436f55d9ccee	t
571450f2-607d-491a-808c-9ecb10d7e094	128f07df-b765-42cb-9420-3ffc8145ecc9	NMRK	EQUITY	USD	921c0fea-8666-4ccc-a718-cd5e3d3c7b57	t
bacf89ef-1713-4b04-9fab-1cfce672c3d3	258bd190-fdf8-4958-8fab-fe6ca772615b	NNMTF	EQUITY	USD	e8fa0cb3-9ddc-4025-a84b-28a13fb54dac	t
bd06aa79-57b2-41ce-b852-85bea4108d73	78229f55-a5e7-4d56-80ad-b42a2d22304d	NOC	EQUITY	USD	8a010b92-a9f0-434a-8cdf-5ea899dc3e6a	t
714a566f-19be-44f6-bd2c-a8e2724dbc87	78229f55-a5e7-4d56-80ad-b42a2d22304d	NOW	EQUITY	USD	db65ed4c-440a-48e9-8a06-f967adc02ba2	t
e7c69211-a6cd-4d4c-afaa-9d691f44d914	78229f55-a5e7-4d56-80ad-b42a2d22304d	NPB	EQUITY	USD	4a91858e-9c3d-4cac-bac5-0e616ddcbc02	t
30d3de90-b855-4a09-bf9a-06fbde9d7a9d	78229f55-a5e7-4d56-80ad-b42a2d22304d	NRG	EQUITY	USD	3e6847bb-2eec-4fcc-bb04-37f1f34ed80b	t
4f7cd9b5-e0d7-4a67-ab67-5e8f52fe76c7	258bd190-fdf8-4958-8fab-fe6ca772615b	NSANF	EQUITY	USD	5fb3077e-f4ac-4cf2-b742-8a41cc0aeb8e	t
b70780d7-4b70-42ab-af03-2a76588c47b9	78229f55-a5e7-4d56-80ad-b42a2d22304d	NSC	EQUITY	USD	d5c387c4-c2f5-4ff3-8e99-c3ec2daa472d	t
e6ce8f40-9131-4818-b87d-abb6c1edccf2	258bd190-fdf8-4958-8fab-fe6ca772615b	NSGP	EQUITY	USD	26afffdd-58c0-4fdf-b2d0-77fccb92319f	t
242c53b1-d2a5-4c3a-a961-5b2ec8e26a54	258bd190-fdf8-4958-8fab-fe6ca772615b	NSMG	EQUITY	USD	12f0c831-a7a3-4109-9311-799415ba8ce0	t
e631c554-4668-4bfc-853d-28a5f8ee06b2	128f07df-b765-42cb-9420-3ffc8145ecc9	NTAP	EQUITY	USD	395db74e-a938-480b-9328-1c743b619f0e	t
fc74907a-a5db-4347-890d-c7fe7a93a8bb	128f07df-b765-42cb-9420-3ffc8145ecc9	NTRS	EQUITY	USD	5292914a-f7c0-405a-a4a2-1b6a9d48b501	t
209f8a14-dff8-41d5-95b6-123bfffcdc2c	78229f55-a5e7-4d56-80ad-b42a2d22304d	NUE	EQUITY	USD	ec331c9d-8d08-4986-8251-0ce15d3be174	t
df388987-79f1-4bb4-b61d-da096d767695	78229f55-a5e7-4d56-80ad-b42a2d22304d	NUVB	EQUITY	USD	af4fd4e8-53bf-4cb4-844b-5eb9b9f19347	t
4c3b654e-d001-4c3b-a7d1-a1dcc241bf9c	128f07df-b765-42cb-9420-3ffc8145ecc9	NV	EQUITY	USD	c8e79fb4-6139-40ad-806a-88af3c014f7d	t
a4b26cca-01f4-4652-aa9d-c1e7ab79e357	258bd190-fdf8-4958-8fab-fe6ca772615b	NVOS	EQUITY	USD	f33c19a4-74ed-4b8a-a209-f5ee7d12b20f	t
561e7e6c-8c09-405a-8b1d-2cc24694f262	258bd190-fdf8-4958-8fab-fe6ca772615b	NVPLF	EQUITY	USD	a8acd9a4-bf24-4fb4-a20e-bf776a41eb41	t
286a3c41-abf0-4c09-87d2-e1fff5d0e682	78229f55-a5e7-4d56-80ad-b42a2d22304d	NVR	EQUITY	USD	bb1d1e77-5c85-4af4-a72f-6a3af50cd100	t
3e3d8f95-487c-4b91-a8ba-13ae39e7db8e	128f07df-b765-42cb-9420-3ffc8145ecc9	NWS	EQUITY	USD	735af766-2914-4968-99bb-bb168dc93ee4	t
1eb816d6-c7ec-48e2-8edd-296cfd2066b2	128f07df-b765-42cb-9420-3ffc8145ecc9	NWSA	EQUITY	USD	735af766-2914-4968-99bb-bb168dc93ee4	t
bdf2018a-034b-4b94-94d8-85d96348bb0a	258bd190-fdf8-4958-8fab-fe6ca772615b	NXFTY	EQUITY	USD	c29f454d-35ac-4668-8eb5-ad2aa148365b	t
c9b21953-c831-4ac6-83fd-2652bda66ab5	78229f55-a5e7-4d56-80ad-b42a2d22304d	NXP	EQUITY	USD	0f1be77c-3a38-4b96-89b8-062a1706e487	t
573667f9-7d34-4446-95a5-38e56397994e	128f07df-b765-42cb-9420-3ffc8145ecc9	NXPI	EQUITY	USD	47c36f26-604a-4a0d-bc1e-02c3ada3e9af	t
91ba667c-1f53-4989-8a30-559eb106137a	78229f55-a5e7-4d56-80ad-b42a2d22304d	O	EQUITY	USD	33b98fc8-529d-4df6-80c8-dd07ef9acd1a	t
fd711871-782f-4e3d-b7f2-76b9b2793603	128f07df-b765-42cb-9420-3ffc8145ecc9	ODFL	EQUITY	USD	b065b946-47c6-4562-94a5-43ba48b0efcc	t
b90901ba-a466-4bc3-9b66-544620be70b9	128f07df-b765-42cb-9420-3ffc8145ecc9	OHM	EQUITY	USD	a1e61afe-3f60-4e99-a92d-26e2f6f3e683	t
5500ab9b-1273-4b16-867e-157932790a7a	78229f55-a5e7-4d56-80ad-b42a2d22304d	OKE	EQUITY	USD	f7064a4f-0034-488e-b0a4-3f687fbdebd6	t
e4d107da-127e-492a-98ae-8d69035f95a1	78229f55-a5e7-4d56-80ad-b42a2d22304d	OLN	EQUITY	USD	259044bd-6573-417d-81f7-4b2364fdfba2	t
6dbd7b29-0f64-46b1-8ced-465c86718917	128f07df-b765-42cb-9420-3ffc8145ecc9	OM	EQUITY	USD	3af81054-4457-435b-ab0d-4de3a8d970fd	t
d11673e6-4fa7-4aa3-ba2c-4e5373136035	78229f55-a5e7-4d56-80ad-b42a2d22304d	OMC	EQUITY	USD	e7211517-3be0-4b05-bae2-d3c936faaf1e	t
ea6027cd-88e6-4afa-87ac-c84cf976bf13	2d45ddda-336b-420b-9e1b-3f16fcd571f8	OMH	EQUITY	USD	1979d983-4dc4-42dc-a473-590591c7b177	t
e59a7060-21df-43db-a367-a07fc927aa67	d0e72bda-a80b-4248-8822-8282d3b87d08	OMSW	EQUITY	USD	3c39f0e8-1245-40b0-bdcd-1d5e1d5e3131	t
b3ab6563-ed94-4aba-b989-2b62ecfe544f	128f07df-b765-42cb-9420-3ffc8145ecc9	ON	EQUITY	USD	f01214b1-ac92-43f7-b4cb-026f7bd36a8f	t
d4e8c59c-ba82-4116-834b-af8e77e5cedc	78229f55-a5e7-4d56-80ad-b42a2d22304d	ORCL	EQUITY	USD	3a3976ea-a631-4685-9f4c-65214aaee88b	t
439b96e3-2a9f-4655-a9f7-decb3ee8e3bb	128f07df-b765-42cb-9420-3ffc8145ecc9	ORLY	EQUITY	USD	8a7d96b2-e828-4cfb-85e3-805d8d8204e3	t
dfd8d77c-28fc-42b7-aee4-e8ee98a199f9	2d45ddda-336b-420b-9e1b-3f16fcd571f8	OSW	EQUITY	USD	bd4322fe-3a24-4f0a-a061-7e785c0476ac	t
0dde97f9-dc1d-4c6d-a440-9a6018a66945	78229f55-a5e7-4d56-80ad-b42a2d22304d	OTIS	EQUITY	USD	0e396e6c-9003-4126-9038-7b24c6fdd8ac	t
cd22ab23-aece-4ef3-8d9c-3aa595b06df2	78229f55-a5e7-4d56-80ad-b42a2d22304d	OXY	EQUITY	USD	c85500d6-e1cc-4231-b6a6-cd623b358c31	t
5e9baac4-3b01-43c9-a3c1-cbd04d8ab6cb	78229f55-a5e7-4d56-80ad-b42a2d22304d	P	EQUITY	USD	b82d46c3-21cc-4bfe-90dc-96bfd27ba22e	t
d4a049f3-b014-422b-b8f2-637fa3b928de	128f07df-b765-42cb-9420-3ffc8145ecc9	PAL	EQUITY	USD	52844219-d456-4b59-b2cf-b4045d61bddd	t
0c1174dc-38f0-42ff-95cb-cfb671933d16	d0e72bda-a80b-4248-8822-8282d3b87d08	PALOW	EQUITY	USD	97e388f0-e3b5-42bd-9cf6-a22af4a43a8f	t
3df21e3e-4e68-443a-b205-17b79590a498	78229f55-a5e7-4d56-80ad-b42a2d22304d	PAR	EQUITY	USD	2d1d0fa8-0187-4dc3-bb05-2c39267c0bb1	t
878e655a-1da0-47a4-a8de-569a0a3b248d	78229f55-a5e7-4d56-80ad-b42a2d22304d	PARR	EQUITY	USD	c41471b8-3337-44bb-9438-8d0541dd1388	t
09423e60-ec30-46fb-a47b-dddb092bb31c	128f07df-b765-42cb-9420-3ffc8145ecc9	PAYX	EQUITY	USD	f0c6e32b-48ec-4679-aeae-b19e4b04add8	t
9e8fa38c-9a2e-4c37-9882-f90cec8310b9	78229f55-a5e7-4d56-80ad-b42a2d22304d	PBI	EQUITY	USD	a1900b0e-f92c-407f-9797-7ccbab8e0051	t
224c8e40-169a-4973-93e3-694cfd2cdcb8	128f07df-b765-42cb-9420-3ffc8145ecc9	PCAR	EQUITY	USD	4ec2a23e-7caa-42bb-8c07-296d42f526c7	t
fbbdf773-c6c0-4606-b2fa-36ebf5478385	78229f55-a5e7-4d56-80ad-b42a2d22304d	PCG	EQUITY	USD	5736e105-7f1c-4ba5-b2cf-fa987a23b57a	t
57774b9b-ee96-44d0-9a34-e510835a0a00	a6ad5c71-c962-4662-9a77-f56585b60e82	PCLI	EQUITY	USD	9cb5bcf1-6699-4fb4-ab57-92d1f211a3df	t
1996c6a9-05df-4f0e-8dd3-3118e23fdd20	258bd190-fdf8-4958-8fab-fe6ca772615b	PCRDF	EQUITY	USD	9def66bf-7353-4931-99e0-10741d638cc2	t
bea51d35-c4ad-406c-8f8d-c8c303a0fb52	2d45ddda-336b-420b-9e1b-3f16fcd571f8	PCSA	EQUITY	USD	16bfa097-9ddc-4b54-b5d7-77c97652ad60	t
92c516b1-3488-4a7b-a9ad-fbfe2368874e	258bd190-fdf8-4958-8fab-fe6ca772615b	PCST	EQUITY	USD	2724ef12-052e-40d8-addb-5bdcc5f7c615	t
8fe68ac3-bae4-4694-a26a-c3865cb2bab4	128f07df-b765-42cb-9420-3ffc8145ecc9	PCVX	EQUITY	USD	b3fea898-2099-4aba-98fd-a93ac70e2709	t
eb42dc0a-a57c-4310-bfe1-f086b5fa972d	78229f55-a5e7-4d56-80ad-b42a2d22304d	PDS	EQUITY	USD	14e62cab-e721-4f44-8803-c14906ef8fd9	t
ef42a369-a324-44d9-ba6c-8cbe2ee934eb	78229f55-a5e7-4d56-80ad-b42a2d22304d	PEG	EQUITY	USD	d02ada49-3c71-4b73-bdaf-e7cc0825d1c4	t
e6e1b028-c530-4572-baba-5fad0e40a592	258bd190-fdf8-4958-8fab-fe6ca772615b	PEGRY	EQUITY	USD	84b2fe2b-cce3-409a-854a-8d85db66f1e0	t
043c5ef9-e94d-443b-9f0e-03a827c350b1	258bd190-fdf8-4958-8fab-fe6ca772615b	PELAF	EQUITY	USD	11dafdd2-0d55-4644-81bc-3acc6ae9a63e	t
80f19d33-3a5e-4140-a6f2-a235ef867043	128f07df-b765-42cb-9420-3ffc8145ecc9	PENN	EQUITY	USD	6ec8bcb8-44a4-481b-9116-6313311fc5d2	t
8a99e201-5d24-4898-be86-8ea488282b35	128f07df-b765-42cb-9420-3ffc8145ecc9	PEP	EQUITY	USD	73e5ab91-5a4a-45d2-b8db-cd1c86ebdc94	t
d2e394dc-a7bb-4f36-9bad-88debd0c8686	78229f55-a5e7-4d56-80ad-b42a2d22304d	PFE	EQUITY	USD	e1db5c6a-9e43-4f5a-9c98-95603fa61ef7	t
4e8039ba-b0a6-4008-a311-6867a518ccd6	128f07df-b765-42cb-9420-3ffc8145ecc9	PFG	EQUITY	USD	d9799c91-98b3-4229-9260-a0ed2f513b32	t
a1ab895c-fdb4-4890-9bf9-f0b123283186	78229f55-a5e7-4d56-80ad-b42a2d22304d	PG	EQUITY	USD	3f47077a-9181-4f82-be18-693e04d509ef	t
4a4d0575-0291-4c3c-88ea-38981e0e5612	78229f55-a5e7-4d56-80ad-b42a2d22304d	PGR	EQUITY	USD	586f9197-86ea-4fd5-8295-58c34432ff80	t
0485122e-8402-4f43-81ef-50818fc58af7	78229f55-a5e7-4d56-80ad-b42a2d22304d	PH	EQUITY	USD	563ee745-a58a-437d-85f8-aa615381d053	t
1b228a44-f348-4e6f-8134-8dfa340405a1	78229f55-a5e7-4d56-80ad-b42a2d22304d	PHM	EQUITY	USD	fceebc0c-c3de-452c-b593-f52f61195d54	t
07091d29-b473-4cf2-a096-6cb9ad6a472a	db939731-a169-4b75-b7e3-c5f65b75881a	PHNMF	EQUITY	USD	d77e1b73-5bc2-453c-b278-50b1a4cb3912	t
82820919-2065-425b-9176-ecc59dc89327	258bd190-fdf8-4958-8fab-fe6ca772615b	PIFMY	EQUITY	USD	8e4fa5b9-78c3-495a-a50e-feed487be527	t
d454c71d-0312-41c6-81bb-a53effbf9773	258bd190-fdf8-4958-8fab-fe6ca772615b	PITPF	EQUITY	USD	be98e63f-a1d5-4445-bc87-560032abae88	t
7b360630-9634-4b77-bcf8-1224c0ea12f6	78229f55-a5e7-4d56-80ad-b42a2d22304d	PKG	EQUITY	USD	12b93f91-e4b8-47c7-ba88-a4640fb994d4	t
cdb6cbf5-e0d3-4163-8d8f-9fcfb83b0841	258bd190-fdf8-4958-8fab-fe6ca772615b	PKRKY	EQUITY	USD	95189c0c-58b7-4ec9-aa29-e005dd80bb3e	t
40683a31-0d0c-4647-a3ea-39dab65286c3	78229f55-a5e7-4d56-80ad-b42a2d22304d	PL	EQUITY	USD	27a99f6d-8017-40dd-8886-08a867b8ce53	t
63161858-ad84-414f-b14a-aaed4a81011d	d0e72bda-a80b-4248-8822-8282d3b87d08	PLBL	EQUITY	USD	75e45444-0f11-4035-83b0-47c4ffd092d2	t
210afed9-8d69-445f-b020-514cf1530288	78229f55-a5e7-4d56-80ad-b42a2d22304d	PLD	EQUITY	USD	2ad9c12f-9b96-4e43-a916-8c38daffcc5f	t
5ebc1937-b277-4f0f-828b-f3aacd59cd80	258bd190-fdf8-4958-8fab-fe6ca772615b	PLFF	EQUITY	USD	88d13ca5-f7ae-4031-9f05-0f376fc30d78	t
93d06dff-59b6-4c1b-bb45-02e090d1627e	258bd190-fdf8-4958-8fab-fe6ca772615b	PLLMF	EQUITY	USD	83343160-16ff-40ae-9ad5-56fb5de3422a	t
b7c553b4-616b-42d1-99d9-710c1bca0ff9	78229f55-a5e7-4d56-80ad-b42a2d22304d	PLNT	EQUITY	USD	96d7a2dd-103c-4f5b-9530-160f9bb05a69	t
7f542113-3e59-4489-b5e7-2ce446f0babb	78229f55-a5e7-4d56-80ad-b42a2d22304d	PM	EQUITY	USD	9212d4c6-1956-41d9-8259-24bb0904d0a9	t
f2c39167-333b-4e6f-b20a-e6ba45b8d344	258bd190-fdf8-4958-8fab-fe6ca772615b	PMDKF	EQUITY	USD	e12f01b6-d0bf-433d-802c-488f5cb619d8	t
26e8b868-f2e7-4843-bd9c-6e019f957c2f	258bd190-fdf8-4958-8fab-fe6ca772615b	PMMBF	EQUITY	USD	76640fdc-7e98-4691-a9fa-9e3e2488759d	t
611140ca-ee3c-425d-b245-443ff8006038	78229f55-a5e7-4d56-80ad-b42a2d22304d	PNC	EQUITY	USD	4ed25327-465c-4c25-a971-e3d8e6cbdbe1	t
a7086157-3ee9-4e09-9f0a-18f4194990d5	258bd190-fdf8-4958-8fab-fe6ca772615b	PNMXO	EQUITY	USD	d4d90381-7da2-4b8a-9e65-f2d02f40cdc1	t
ccdcbe4a-9af1-4e54-a6b3-fddbdab5a6b1	78229f55-a5e7-4d56-80ad-b42a2d22304d	PNR	EQUITY	USD	f79919d7-af42-4449-a325-aeec3eb276ed	t
32f43dd2-ee89-45c8-a11b-70837931cc51	78229f55-a5e7-4d56-80ad-b42a2d22304d	PNW	EQUITY	USD	f428f985-f14b-4e4d-9416-39aa7fa6ce7c	t
d7ec2ba4-d5ca-42a3-a584-b15047f74915	128f07df-b765-42cb-9420-3ffc8145ecc9	PO	EQUITY	USD	70ec9e4f-0b3b-4871-9c28-635c894f516d	t
b9e6e808-4d32-4794-801f-b6bb913354cf	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	POAS	EQUITY	USD	f58539d1-6451-4b0b-ab70-a59aed3e29af	t
9c62abc6-6006-4f92-8db7-fe0a4125467e	128f07df-b765-42cb-9420-3ffc8145ecc9	PODD	EQUITY	USD	b89fe651-23b8-4ac5-9266-cb68e62a22b7	t
9e828609-b5eb-4256-9baa-70b3861085ab	128f07df-b765-42cb-9420-3ffc8145ecc9	POO	EQUITY	USD	517ad513-a9fb-45fc-a483-27df73984ff9	t
971dd853-5559-4113-9330-4353e2db57c7	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	POSAF	EQUITY	USD	98aa438f-e98c-4b64-ae70-3405edfe27a3	t
bdb56599-9df9-4a57-a41b-025608579a2b	a6ad5c71-c962-4662-9a77-f56585b60e82	POSC	EQUITY	USD	0b896921-953a-45e3-991e-d9bf7e502063	t
3bff0f3e-ca9b-4d86-8591-bdae5a991770	78229f55-a5e7-4d56-80ad-b42a2d22304d	PPG	EQUITY	USD	21a50f3e-a916-488a-905a-514b3704c1b6	t
e9b8547b-00e3-433c-853a-fe089675ca0b	78229f55-a5e7-4d56-80ad-b42a2d22304d	PPL	EQUITY	USD	4500d079-6641-4307-b8de-612c738e8588	t
fbe04be3-d730-4d79-b4f2-d05ba61601f4	258bd190-fdf8-4958-8fab-fe6ca772615b	PROSY	EQUITY	USD	6875e3ff-99be-48f2-9324-444ad4ddc367	t
9e3c6c68-8910-4873-966c-0716374097fd	78229f55-a5e7-4d56-80ad-b42a2d22304d	PRU	EQUITY	USD	f4910f45-280c-4f09-aa37-710a76923de7	t
71210e9a-bcd0-4df6-ad4e-bd224ad76f30	78229f55-a5e7-4d56-80ad-b42a2d22304d	PSA	EQUITY	USD	39f56ed5-fab7-4323-9c01-988ee5a2de55	t
e6e3bd01-8dd3-4efe-821c-8907e5a42122	128f07df-b765-42cb-9420-3ffc8145ecc9	PSKY	EQUITY	USD	518b33f3-826d-48f8-b4fc-d70e6823c498	t
dca1affc-d81f-481c-ad96-39c2ba8e9466	78229f55-a5e7-4d56-80ad-b42a2d22304d	PSX	EQUITY	USD	dbacf78e-18eb-4023-8aa0-2ec86c044414	t
23d73514-daf8-48ea-af2e-656377e0ed31	d0e72bda-a80b-4248-8822-8282d3b87d08	PTAC	EQUITY	USD	982edfef-c87a-4d90-8f6d-bab501d97d15	t
f56879fb-6c84-4fb0-a634-f6fadd2b3b37	128f07df-b765-42cb-9420-3ffc8145ecc9	PTC	EQUITY	USD	d486f324-d462-4b70-ac15-3721799f0ba9	t
4bf934b1-5c46-4623-9868-975711a23399	258bd190-fdf8-4958-8fab-fe6ca772615b	PUKPF	EQUITY	USD	8c626b29-eb60-4d7f-9e37-7aa5f603a06b	t
2b6c4fb2-d295-4006-b6de-5577f9aeac9d	78229f55-a5e7-4d56-80ad-b42a2d22304d	PWR	EQUITY	USD	bbc3f27e-b457-47f0-8eeb-f69186b4ff2e	t
279fd5bb-4ea8-44b5-802f-7ec248726b6e	78229f55-a5e7-4d56-80ad-b42a2d22304d	Q	EQUITY	USD	06ab6846-c1a3-439c-9632-c8b044b912f5	t
2fd83faa-6c7a-4ab1-b126-5dad9638deb7	128f07df-b765-42cb-9420-3ffc8145ecc9	QBTS	EQUITY	USD	cb78a3e4-5678-452f-bef2-168f0725a099	t
6bbfec3a-c89b-42ef-8128-ff65f12b28b2	128f07df-b765-42cb-9420-3ffc8145ecc9	QCOM	EQUITY	USD	a2cec92b-a1d0-4379-b777-d1ee0ecb0721	t
d2b2942a-79ea-4643-bd8d-40b71958146d	78229f55-a5e7-4d56-80ad-b42a2d22304d	QGEN	EQUITY	USD	ce330384-7f2d-4c58-81d5-7b1cc999391b	t
7730b5dc-ac48-467f-9273-2f5c1d40e9ae	258bd190-fdf8-4958-8fab-fe6ca772615b	QNXC	EQUITY	USD	6a2312bc-1854-4ac9-afe1-9ac08cc627d3	t
f4c96367-edbf-467c-86ca-3e6bf217710a	258bd190-fdf8-4958-8fab-fe6ca772615b	QWTR	EQUITY	USD	f983489f-edf9-48a5-be1a-76ab9c50eda2	t
d9bf1ea5-6b67-4800-936f-3a1981fdfc4c	2d45ddda-336b-420b-9e1b-3f16fcd571f8	QXL	EQUITY	USD	81f49e9b-43aa-4e9e-97f6-600a404eb8aa	t
d3dae1b2-5e33-4c52-b470-ec9faccc7ad8	258bd190-fdf8-4958-8fab-fe6ca772615b	RADLF	EQUITY	USD	e8cc756a-4ec7-4725-bb49-70ec411287ce	t
ec2ecd82-033e-40df-bf0d-b9d7cea3bd12	258bd190-fdf8-4958-8fab-fe6ca772615b	RBCL	EQUITY	USD	50ac0fb4-02fa-48a7-84d8-024acbeae1b2	t
a66fad7d-27e6-468f-a8cf-0c76438affcc	78229f55-a5e7-4d56-80ad-b42a2d22304d	RCL	EQUITY	USD	edf7318b-2b19-40bf-98a8-197958612257	t
04090820-cb24-4f94-8f07-f37825c7da1d	258bd190-fdf8-4958-8fab-fe6ca772615b	RCVHS	EQUITY	USD	7e16f83c-b2d5-457f-9e53-1ffbc3ad52ef	t
90641df8-e736-497b-ad86-51a2104d9cbc	78229f55-a5e7-4d56-80ad-b42a2d22304d	RDDT	EQUITY	USD	195c51f8-734e-4e0e-9316-b4faa0de3381	t
4faca25e-6c13-4feb-8b26-4d811a055582	128f07df-b765-42cb-9420-3ffc8145ecc9	RDT	EQUITY	USD	7fff5307-4ca7-496e-9335-891b80778d6d	t
e5b56edb-f899-40f5-879b-a2f0069e1e61	2d45ddda-336b-420b-9e1b-3f16fcd571f8	REBN	EQUITY	USD	7e62cc22-f93c-4f35-bb77-efc9a24a4fb2	t
b3edbbf2-4c9f-4579-b0be-6df0c3031f3b	258bd190-fdf8-4958-8fab-fe6ca772615b	REEEF	EQUITY	USD	536215f5-2ec5-41f0-bdbe-b432907afaed	t
d7fed2b3-0e47-4ac8-8972-788769ef9445	128f07df-b765-42cb-9420-3ffc8145ecc9	REG	EQUITY	USD	aaa8a884-4dd0-4f44-8f09-d27c27df7542	t
9048be06-777d-4395-8c62-b199b4ad36d9	128f07df-b765-42cb-9420-3ffc8145ecc9	REGN	EQUITY	USD	c2fc7711-c4fe-474f-bbf2-546d5d2ea6e8	t
51b56a77-e075-45fa-93f2-edb1c6eadd97	78229f55-a5e7-4d56-80ad-b42a2d22304d	RF	EQUITY	USD	622d33f0-5138-4c0a-8168-5c5e8c9722ef	t
07618217-602f-43a7-b16e-abd4f8f56eba	d0e72bda-a80b-4248-8822-8282d3b87d08	RFAM	EQUITY	USD	f1b44c03-27a0-4746-a7a1-8ee8e5b9f987	t
d14808c1-88d1-43c5-871d-d4a673a78f23	258bd190-fdf8-4958-8fab-fe6ca772615b	RGNLF	EQUITY	USD	deab507a-d9ab-4fe8-bb62-b4cfd7202fad	t
803b84ff-8243-467b-9448-6332eee16f2e	78229f55-a5e7-4d56-80ad-b42a2d22304d	RGR	EQUITY	USD	884396f1-8108-40f5-bf3e-11e25001926f	t
acbb9b27-f0c4-498a-8e7f-a130cafb64db	258bd190-fdf8-4958-8fab-fe6ca772615b	RITPF	EQUITY	USD	d4e17f8e-9cc1-4990-8b35-d171406940a0	t
8600e0c8-7763-4af9-9d0d-0038a71a0db0	258bd190-fdf8-4958-8fab-fe6ca772615b	RIVX	EQUITY	USD	bffb5091-9b1d-4a42-a951-64d24328fead	t
0ab9026b-639b-4a3f-b870-df4ad460dc17	78229f55-a5e7-4d56-80ad-b42a2d22304d	RJF	EQUITY	USD	47eb536c-a7dc-4492-90d4-9b4964583612	t
6dc988d8-a835-4de2-a689-8effeec4e4b4	2d45ddda-336b-420b-9e1b-3f16fcd571f8	RKTO	EQUITY	USD	4c1ebfd8-13d1-405e-aab8-2e259b9444fc	t
7a3321b0-4dd9-408e-88a4-3d61af011a0b	78229f55-a5e7-4d56-80ad-b42a2d22304d	RL	EQUITY	USD	c778e6b5-23da-41ad-9c9f-9591db493b07	t
cd436aef-049c-4791-a8fa-dc57ab797a80	78229f55-a5e7-4d56-80ad-b42a2d22304d	RMD	EQUITY	USD	a20109d9-1022-4cfe-91a9-0440b7d2ef66	t
d8529645-5ec8-48e6-9a9b-4a53206282ec	258bd190-fdf8-4958-8fab-fe6ca772615b	RMVEY	EQUITY	USD	62f01682-9513-4303-bf0b-b4ab873ee208	t
fcb021c7-1f1a-4fb0-bfa7-859aa30abec5	258bd190-fdf8-4958-8fab-fe6ca772615b	RMYHY	EQUITY	USD	108f8c45-a5ef-4070-be44-303dfe34d596	t
6006e394-82f0-4c88-9b24-ed7ef35506cb	258bd190-fdf8-4958-8fab-fe6ca772615b	RNGG	EQUITY	USD	b77ee450-7687-4740-95c0-2df5a3402d3c	t
8c3553ee-d95c-4d92-9557-16a49a7707d5	258bd190-fdf8-4958-8fab-fe6ca772615b	ROCLF	EQUITY	USD	b6149f65-5588-43a1-b993-56ca0d45269b	t
83dec1f3-77ff-4778-9f0a-4564bb7d6901	78229f55-a5e7-4d56-80ad-b42a2d22304d	ROK	EQUITY	USD	cd541171-28d9-45ad-8355-cffe622bb80c	t
aff3bbcc-18dd-4694-a0fa-1398d095144e	128f07df-b765-42cb-9420-3ffc8145ecc9	ROKU	EQUITY	USD	817f7224-7664-4905-b96c-2d365e0851da	t
424c469d-9418-49c3-88b5-bc752d86ad8c	78229f55-a5e7-4d56-80ad-b42a2d22304d	ROL	EQUITY	USD	46a722b6-b1a2-4422-9cff-fcd8a2924d78	t
1954db0f-d001-44a8-a1bd-14e20ced88e0	128f07df-b765-42cb-9420-3ffc8145ecc9	ROP	EQUITY	USD	34a2b646-7c6f-46e2-8ee7-274f121fe2df	t
95e9fe9e-9b03-4b42-b922-e862f77930cf	128f07df-b765-42cb-9420-3ffc8145ecc9	ROST	EQUITY	USD	87c96a26-82af-43a0-92c9-8b91328aab06	t
a107ceb1-d606-469a-a966-677ddc1e8ba1	258bd190-fdf8-4958-8fab-fe6ca772615b	RPGLF	EQUITY	USD	dfbcc7f0-9f42-4d06-a318-bb9c214f3bf8	t
5a4fb9c8-68f4-45b8-8727-0b4dd182f6a0	78229f55-a5e7-4d56-80ad-b42a2d22304d	RQI	EQUITY	USD	0b7cbe80-931b-42b9-a205-edced1c9e6dd	t
81253d26-62bc-463c-9a99-81ee0d420b5a	a6ad5c71-c962-4662-9a77-f56585b60e82	RSCF	EQUITY	USD	0478002a-175d-462d-a24d-df1f7412f439	t
f83d3f57-0c3d-4076-96c7-f401b92c2b1d	78229f55-a5e7-4d56-80ad-b42a2d22304d	RSG	EQUITY	USD	81ead671-e173-4962-85dd-7f35555e936b	t
38141ad8-815b-4418-a99b-97b9d63d7d3f	78229f55-a5e7-4d56-80ad-b42a2d22304d	RTX	EQUITY	USD	947707ad-cba4-45fd-aa99-87ab8dc49c1b	t
b828f170-ea14-4c25-b422-1ffe34b335b2	78229f55-a5e7-4d56-80ad-b42a2d22304d	RVTY	EQUITY	USD	1ea73937-97ac-4833-a235-c291906eeb88	t
72919e22-0c88-41ad-a72b-1173df1bb89d	2d45ddda-336b-420b-9e1b-3f16fcd571f8	RYM	EQUITY	USD	db2c519c-89aa-45b1-a47c-9bbb682661ab	t
1abdd7f9-507d-47a9-96b4-c8df15f8ccee	258bd190-fdf8-4958-8fab-fe6ca772615b	RYPPF	EQUITY	USD	69cc0634-a022-4197-88c0-434ba4912763	t
643cbf87-b955-4431-a3b7-f1ca7e273089	78229f55-a5e7-4d56-80ad-b42a2d22304d	S	EQUITY	USD	7664724d-c34d-47b7-9f48-3819b8e931f6	t
7758e548-dba6-4c8e-b0d5-3b895ae4a46d	258bd190-fdf8-4958-8fab-fe6ca772615b	SAUHF	EQUITY	USD	cdf93cdf-37ad-468b-9cb3-f24929af59f3	t
f8755537-852d-45c5-bec7-069c65f7a36a	128f07df-b765-42cb-9420-3ffc8145ecc9	SBAC	EQUITY	USD	6fbd1aca-e9c2-472d-8047-8bf0d0e0ea04	t
89862e0c-7909-463f-bb44-001615f4d9eb	78229f55-a5e7-4d56-80ad-b42a2d22304d	SBSW	EQUITY	USD	270a2350-397a-49b4-8e1d-1c3609d5e49b	t
e22c7ae6-5987-434c-85f2-3b1d1cfb9dda	78229f55-a5e7-4d56-80ad-b42a2d22304d	SCHW	EQUITY	USD	3a21a2e8-55a6-48ea-ade0-dc65d0939aba	t
9bc2e625-9965-4fc0-a008-13cace98cd04	d0e72bda-a80b-4248-8822-8282d3b87d08	SCQCU	EQUITY	USD	523f7b8f-1211-4054-8434-fde246a48b8f	t
cf416c27-4f34-4083-ad80-26766d92435c	258bd190-fdf8-4958-8fab-fe6ca772615b	SDTHF	EQUITY	USD	fc810250-9b53-477f-bb30-ef5948a0c356	t
b5615947-30b5-41d2-9620-0d478e91ee5c	258bd190-fdf8-4958-8fab-fe6ca772615b	SEELQ	EQUITY	USD	e1314c42-48bb-4f4a-95a8-d66ba3c24e76	t
163a2504-afd0-47c3-9888-ef5d79be60a6	db939731-a169-4b75-b7e3-c5f65b75881a	SEOAY	EQUITY	USD	707ebf7e-eb22-463f-999c-2c5f9b0ca2ad	t
8bc1b9e3-8b26-4460-afb3-92f69dc34412	db939731-a169-4b75-b7e3-c5f65b75881a	SEOFF	EQUITY	USD	707ebf7e-eb22-463f-999c-2c5f9b0ca2ad	t
1833afba-5944-4416-8389-25d796a05980	258bd190-fdf8-4958-8fab-fe6ca772615b	SESPF	EQUITY	USD	e9fb64dc-3ca4-474d-a4a9-13a7976df4d4	t
2eef1a8d-313d-4ef7-8a01-67b2dd159d13	258bd190-fdf8-4958-8fab-fe6ca772615b	SHGR	EQUITY	USD	f34c71da-17c2-4924-90c1-a9a68e1bb08f	t
0aa5a2f0-4fb7-4cf8-b58d-961060ebc000	258bd190-fdf8-4958-8fab-fe6ca772615b	SHNDY	EQUITY	USD	aec0f772-4b5e-4519-a0d9-e318ae2adfce	t
aebb6007-2d3c-4acc-a3c8-1e484e5d6661	78229f55-a5e7-4d56-80ad-b42a2d22304d	SHW	EQUITY	USD	d2ea43d8-75e9-4db7-bbec-79f9e6b7267c	t
a1781f82-1219-444d-8abd-1c440b7f2828	258bd190-fdf8-4958-8fab-fe6ca772615b	SHWDY	EQUITY	USD	ef69653d-9f35-4ea6-a646-a7604dacf958	t
75af5994-c6f9-4f52-b972-7b1408185895	78229f55-a5e7-4d56-80ad-b42a2d22304d	SIND	EQUITY	USD	23cb4480-3a33-4acc-9c2d-e2262a4c841b	t
a13ff27a-38f4-44fe-8624-d5738054c6e8	258bd190-fdf8-4958-8fab-fe6ca772615b	SIRZF	EQUITY	USD	ca61d96f-de3c-4354-ba26-8b90fd63620e	t
9397f346-e9d9-48a5-814c-e777bf9b1b1e	78229f55-a5e7-4d56-80ad-b42a2d22304d	SJM	EQUITY	USD	c289a7e3-cc07-468a-a4a1-ff8620fd5c81	t
a2488522-be3e-43d5-837e-4d6d186cd6ed	258bd190-fdf8-4958-8fab-fe6ca772615b	SKBNF	EQUITY	USD	e8645de0-a130-4eaf-93e9-9e3ae2f0c259	t
9cb401b3-ac77-49da-b8a4-f903e70ca48e	258bd190-fdf8-4958-8fab-fe6ca772615b	SKLUY	EQUITY	USD	74d27a7a-0773-4317-aab0-1a8e0590a430	t
1589a262-9beb-40c2-89a8-b1f36ce937f9	78229f55-a5e7-4d56-80ad-b42a2d22304d	SKM	EQUITY	USD	c1085cd3-7781-4786-8b47-330f45c998cf	t
62e20482-18c3-4f26-bd29-fbbb1283ea75	78229f55-a5e7-4d56-80ad-b42a2d22304d	SLB	EQUITY	USD	393c332f-ded5-40d9-bb22-0d866547c542	t
c398f9d1-d34f-4de6-aacb-395dc3d05663	258bd190-fdf8-4958-8fab-fe6ca772615b	SLNLF	EQUITY	USD	900ddf4b-ef99-4e48-9d61-05694717a628	t
0da26164-e6d7-4b9d-b6df-e0ea9e0709cd	128f07df-b765-42cb-9420-3ffc8145ecc9	SMCI	EQUITY	USD	8b0a7402-9239-44cf-b536-62f630a71e29	t
a7f26726-da25-4b1d-8b79-cdcbb3482b6f	db939731-a169-4b75-b7e3-c5f65b75881a	SMDRF	EQUITY	USD	93d0d7b7-9006-4ff5-a884-240a2539ad4f	t
6739b0b3-2faf-40bf-8740-89a649b9460a	258bd190-fdf8-4958-8fab-fe6ca772615b	SMTGF	EQUITY	USD	595e205b-d3ef-4778-98b5-a483cc5d89da	t
da7fcb4e-9df9-42d0-a5d7-2f325228865e	78229f55-a5e7-4d56-80ad-b42a2d22304d	SNA	EQUITY	USD	f81161b9-aadd-493f-9605-34da2a9f6c20	t
e919acba-d59c-47b6-9392-95c157747820	258bd190-fdf8-4958-8fab-fe6ca772615b	SNAX	EQUITY	USD	7f8fff54-8668-4724-bf8a-ff8f8049f1f8	t
f84fe81e-7337-497c-9937-401772b7341d	128f07df-b765-42cb-9420-3ffc8145ecc9	SNDK	EQUITY	USD	b86da64c-be9b-46ac-9e51-8ec9874f7836	t
68a3a1a8-01e1-483f-be8b-ea3cc32f891c	78229f55-a5e7-4d56-80ad-b42a2d22304d	SNOW	EQUITY	USD	1854fc33-9f8d-4ff6-bc80-3dbe7dfcfafd	t
4f79a82d-d6f6-4205-9a7d-c154bb8bb1cf	128f07df-b765-42cb-9420-3ffc8145ecc9	SNPS	EQUITY	USD	c665289a-2dc3-4654-a475-386c6769809c	t
68ef479d-8e73-48d7-9861-91aba2bff247	258bd190-fdf8-4958-8fab-fe6ca772615b	SNPW	EQUITY	USD	bd7d35b6-8822-47c2-bb2a-1f375f6e1305	t
78893a37-32db-4a1e-9d19-43646052e177	78229f55-a5e7-4d56-80ad-b42a2d22304d	SO	EQUITY	USD	e87a277a-6a1f-4b6a-a2c7-d86c10b5db27	t
99f71bfe-3133-4365-81ec-c2ef71329f7f	128f07df-b765-42cb-9420-3ffc8145ecc9	SOFI	EQUITY	USD	b38d8786-9528-4a3e-b0fb-d16797de06a5	t
8577ff11-58dd-4f21-a368-586c60f7981b	78229f55-a5e7-4d56-80ad-b42a2d22304d	SOL	EQUITY	USD	2003dc2c-8c53-4484-aee3-2c84be6933a0	t
3f9467e3-b072-4163-b3ee-2766fc611039	78229f55-a5e7-4d56-80ad-b42a2d22304d	SOLV	EQUITY	USD	47f023d0-5858-4122-ba76-3d82a458391c	t
773c8ada-5a65-4405-95e5-94d49d175813	a6ad5c71-c962-4662-9a77-f56585b60e82	SOMC	EQUITY	USD	d7357d17-7721-4e16-a590-b591965c10d4	t
efb3b0d1-6ab8-4106-863b-521ad627ebb1	258bd190-fdf8-4958-8fab-fe6ca772615b	SPARF	EQUITY	USD	2571c98c-33ca-4a9b-9fbf-8a5400e5ac6f	t
0dae6d65-1087-4f9f-843e-17ea1c3a0b5c	128f07df-b765-42cb-9420-3ffc8145ecc9	SPCX	EQUITY	USD	8b850232-83ae-43f5-89ec-76c44237a6b7	t
62c0cbfa-cc21-4e71-82a4-4b0eb0691fb3	78229f55-a5e7-4d56-80ad-b42a2d22304d	SPG	EQUITY	USD	bf5ac5f4-8d55-4a3c-8524-b1ed65f71e31	t
31ec8b6f-4f81-449d-a53c-8d76653f6476	78229f55-a5e7-4d56-80ad-b42a2d22304d	SPGI	EQUITY	USD	65c60d57-8b8d-40b4-8c72-6b5ddc5ccd0c	t
9f86510a-ca46-4794-bcef-3b38dff28156	128f07df-b765-42cb-9420-3ffc8145ecc9	SPL	EQUITY	USD	7a4c8be9-1279-4723-bae5-9de11f336836	t
b4cd5762-cd71-46dd-99d0-717f2d64e1ff	78229f55-a5e7-4d56-80ad-b42a2d22304d	SPOT	EQUITY	USD	ba546120-22b7-4d9d-a193-1b311c67bcd3	t
2151761a-50a0-419c-b155-85a26f29b6ef	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	SRCRF	EQUITY	USD	012ec8b2-5efe-4a60-991e-2c71ebe18b6a	t
ac2d8356-cca6-475f-8c7b-9abfdba83a7d	78229f55-a5e7-4d56-80ad-b42a2d22304d	SRE	EQUITY	USD	75000aac-4516-4878-9613-934c3bde1278	t
a05821f7-384c-48fd-9fb4-b6ca6d934133	258bd190-fdf8-4958-8fab-fe6ca772615b	SRSG	EQUITY	USD	9e0a1872-446a-4782-bc3c-a20f47f47eca	t
aa0c8db8-7b09-4ce5-bd5b-b3dfe4f6bb48	78229f55-a5e7-4d56-80ad-b42a2d22304d	SRV	EQUITY	USD	db2d9a62-e0df-4764-9470-e130ecfed483	t
490e4c4e-7b41-4d40-96fa-ff3aa49bba9b	258bd190-fdf8-4958-8fab-fe6ca772615b	STBFF	EQUITY	USD	e44e3b44-ae28-46dd-9e67-e3b107fc532b	t
88efcbd7-a71f-4374-ade4-56e247ef9730	78229f55-a5e7-4d56-80ad-b42a2d22304d	STC	EQUITY	USD	90e37724-0a10-46c0-ae85-46c922e9f5c9	t
90d0f54d-bb59-42a5-a726-952ad6d96324	78229f55-a5e7-4d56-80ad-b42a2d22304d	STE	EQUITY	USD	7aa04580-986c-4131-8a9f-af28527c6193	t
aaf1ea49-8d4d-4a76-a8ca-42ddf907142c	258bd190-fdf8-4958-8fab-fe6ca772615b	STKCF	EQUITY	USD	2e35ac3c-cb50-418b-92f8-555f18de2f51	t
570b9cd1-3f74-4d16-b3b6-4296416861bc	128f07df-b765-42cb-9420-3ffc8145ecc9	STLD	EQUITY	USD	bcda1c81-dece-4b4f-a996-a3ea5210a012	t
e4ee09a6-f6d8-4574-ae36-03f145c0ed9e	78229f55-a5e7-4d56-80ad-b42a2d22304d	STT	EQUITY	USD	a7e3c1b1-c1da-4919-bd7f-82837b3a0963	t
d174bc05-a8a6-4af6-92f1-e05ecdf129f7	128f07df-b765-42cb-9420-3ffc8145ecc9	STX	EQUITY	USD	43046953-8cf3-4082-8d1e-79fbf87a8e83	t
6c2fb646-f3f4-475f-b8cb-6e3bbf68ab36	78229f55-a5e7-4d56-80ad-b42a2d22304d	STZ	EQUITY	USD	737988d8-0e83-4ea8-b22b-e0fc3a2a057c	t
1fee3391-b81b-41e2-b126-822af974c29d	258bd190-fdf8-4958-8fab-fe6ca772615b	SUIAF	EQUITY	USD	9531ba60-a3e3-4eb1-ba8b-477cc8de39ce	t
f6b977c2-fd71-4b79-8b36-45a2b57f87dc	258bd190-fdf8-4958-8fab-fe6ca772615b	SVCBF	EQUITY	USD	5379dda9-42f0-45fd-bb72-9b519bdf3ca5	t
b9875646-955c-43ea-877a-71cb44bda0e0	258bd190-fdf8-4958-8fab-fe6ca772615b	SVUHF	EQUITY	USD	db410f2d-8a24-430c-b38e-63c3d7658167	t
f9e667a2-b439-4e40-b0d1-fa68c60a1a46	78229f55-a5e7-4d56-80ad-b42a2d22304d	SW	EQUITY	USD	148d4acb-b59e-414a-947a-c1fabd67ebad	t
80962f65-63df-4c49-99db-07136f9b3306	78229f55-a5e7-4d56-80ad-b42a2d22304d	SWK	EQUITY	USD	c6a87ec2-549d-47c1-b120-e73ed9aabe5e	t
eabecc02-d896-434a-b3dd-a48501ad7ee3	128f07df-b765-42cb-9420-3ffc8145ecc9	SWKS	EQUITY	USD	2ae168b0-f3af-4c90-bc7c-ce9e40269005	t
f25861dd-44d7-4d5c-ba13-8d0d222e9fa7	258bd190-fdf8-4958-8fab-fe6ca772615b	SWPFF	EQUITY	USD	659aa198-22c5-4ef4-9c03-5d8d1f264121	t
5a23247a-7ab0-491c-b9f0-0808af3fae06	258bd190-fdf8-4958-8fab-fe6ca772615b	SWRL	EQUITY	USD	32fbf3b7-b1bc-4049-9024-c01d772dce26	t
6869fee1-8b3e-4591-8e0a-985185fb9d22	78229f55-a5e7-4d56-80ad-b42a2d22304d	SYF	EQUITY	USD	a33f4ec4-5acf-423a-9764-a97b3bc527e8	t
db1e31bf-d9d5-45cb-b24c-c44ab61990e9	78229f55-a5e7-4d56-80ad-b42a2d22304d	SYK	EQUITY	USD	f1a3f455-37d7-4e93-9784-6f15578d9b87	t
8687c6a0-caf9-43da-ac71-db6826999e66	78229f55-a5e7-4d56-80ad-b42a2d22304d	SYY	EQUITY	USD	ef4e6974-adad-4008-9b06-0133eb279071	t
b5306d4b-97b8-4184-ab6b-a679cfad6394	d0e72bda-a80b-4248-8822-8282d3b87d08	SZZLR	EQUITY	USD	d5e8dc09-be11-4b49-96f1-d2f092bda5ec	t
f070d972-2dcf-4ad0-81f1-6b14d20a6701	78229f55-a5e7-4d56-80ad-b42a2d22304d	T	EQUITY	USD	59a8c456-2bb7-45d3-a456-a36651271549	t
de22a390-83b9-424c-9861-f6ca4a3b2487	78229f55-a5e7-4d56-80ad-b42a2d22304d	TAP	EQUITY	USD	1ce01171-450e-4cfb-b481-a9dd93e10f17	t
18692aa0-d3ae-4f00-a60e-8a450f65b836	a6ad5c71-c962-4662-9a77-f56585b60e82	TBBA	EQUITY	USD	8208a1fe-034c-4192-a210-8ea410569534	t
a5e6b27d-317e-4d6d-9e6e-96fc3d3d91c3	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	TCEFF	EQUITY	USD	7f1daac9-362c-44b0-8aa9-2294a17d20b6	t
6d5f8598-e8da-43b1-9049-e2725d6eb839	258bd190-fdf8-4958-8fab-fe6ca772615b	TCRI	EQUITY	USD	23ee918c-62e9-4f4f-86c7-65a1174f5934	t
63cc7486-17b1-40c3-92a7-a2f165df6970	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	TCVNF	EQUITY	USD	65cf3b27-92b4-4e82-a85d-63e79856e87d	t
71e5753d-9678-45c5-8fdd-288f8b955e31	78229f55-a5e7-4d56-80ad-b42a2d22304d	TDG	EQUITY	USD	f4fbcd12-38d5-4da7-b580-f450ed832b6b	t
40e65303-0622-4eae-826a-70f19e61003d	78229f55-a5e7-4d56-80ad-b42a2d22304d	TDY	EQUITY	USD	15843fbf-a837-44f5-a0af-50dcc3948a8b	t
4ef44d25-11a6-4f13-86f0-3493f9027664	78229f55-a5e7-4d56-80ad-b42a2d22304d	TE	EQUITY	USD	081ca41d-2c30-4de0-a361-fb39057234b7	t
5ec6e352-c8b8-4ee8-befa-22f296ac27d9	128f07df-b765-42cb-9420-3ffc8145ecc9	TEAM	EQUITY	USD	4838fed7-fda2-48af-b9f5-1656dadffe23	t
0b882782-3261-47ee-9da1-16c7f2cf318b	128f07df-b765-42cb-9420-3ffc8145ecc9	TECH	EQUITY	USD	1c96c40e-b391-405b-bbae-877c1b7da7bf	t
6c5ef6d2-0b5f-4e3b-8fe6-1568a64e79e1	78229f55-a5e7-4d56-80ad-b42a2d22304d	TECK	EQUITY	USD	1afb0045-bd50-4296-acbb-e1a3576699a3	t
a6c48b4b-159b-4ffa-940f-9c8bb69ef068	78229f55-a5e7-4d56-80ad-b42a2d22304d	TEL	EQUITY	USD	dfe30118-5134-4b98-8e4d-d6e98d712c84	t
74a99c56-e799-4953-9348-5310ea9275a7	128f07df-b765-42cb-9420-3ffc8145ecc9	TER	EQUITY	USD	d7511ca6-4895-4cde-bc11-c15e3681bb3e	t
6031a7ab-9454-42a5-85b1-0cf526c0034e	258bd190-fdf8-4958-8fab-fe6ca772615b	TEXG	EQUITY	USD	9af5f3d8-833e-41a5-ad0a-62c6d9c69b83	t
8a22d813-3954-4e7b-aae5-6ecad4f9a7da	78229f55-a5e7-4d56-80ad-b42a2d22304d	TFC	EQUITY	USD	32972f19-bbea-43ad-a6b1-bdda881e3f46	t
a72e3180-f374-4783-a2e6-da96139d3e92	78229f55-a5e7-4d56-80ad-b42a2d22304d	TGLS	EQUITY	USD	03d6e50f-28aa-4df3-a5d4-0ae8f214140f	t
a4e6fcad-8e73-4010-8978-2ff756d2b051	258bd190-fdf8-4958-8fab-fe6ca772615b	TGNOF	EQUITY	USD	92b92b2a-5902-4fa5-866e-bf03008d1c38	t
44e1ef34-989e-4b8c-b520-50ab4e2698dd	258bd190-fdf8-4958-8fab-fe6ca772615b	TGSHF	EQUITY	USD	9ca44d97-8e6f-41ff-916b-8178a4804d18	t
77ff7f62-4134-4bbb-9b9e-5de05f4ed364	78229f55-a5e7-4d56-80ad-b42a2d22304d	TGT	EQUITY	USD	d568c323-d917-4a11-9b84-d685fcdd9b31	t
d7ed9066-0d89-4dc2-8086-95fc1c554cdc	2d45ddda-336b-420b-9e1b-3f16fcd571f8	THCH	EQUITY	USD	4abb7846-7c8d-401a-a9a7-23aaad4ad1bf	t
c4b99a5b-28ea-4188-afe3-bce6d21b3ef8	258bd190-fdf8-4958-8fab-fe6ca772615b	THEPF	EQUITY	USD	0e1a4dbf-8379-4a82-a143-dc80a633a08e	t
86295e7b-84d7-4493-96b2-76c38cad1565	78229f55-a5e7-4d56-80ad-b42a2d22304d	TJX	EQUITY	USD	9b9eb7f2-9269-4678-be40-b51fc34a21a4	t
d3663279-13f4-40b6-a4a8-21039d8fca3e	258bd190-fdf8-4958-8fab-fe6ca772615b	TKHIF	EQUITY	USD	c4203708-fa3e-412c-a282-429a2b7cda0c	t
c726b9b7-b7e4-421e-9201-6be1dff39b0c	78229f55-a5e7-4d56-80ad-b42a2d22304d	TKO	EQUITY	USD	56668fe8-7c4d-4fa7-bfb4-4c2ddc078b3e	t
daed2edd-4c4c-40dc-80da-520238c53517	258bd190-fdf8-4958-8fab-fe6ca772615b	TKYVY	EQUITY	USD	0d4eafd1-fe00-425e-bc96-dbcbc0eb6a46	t
acf20a00-a071-4637-b471-af5f44f45175	258bd190-fdf8-4958-8fab-fe6ca772615b	TLPC	EQUITY	USD	a49c0571-cd7f-4170-9fa9-9db36c1ca98e	t
7af63dae-cf9d-4023-adfe-37ad091df313	78229f55-a5e7-4d56-80ad-b42a2d22304d	TM	EQUITY	USD	041c8f45-fe0d-4576-aca0-e8b32472b952	t
f7bfbe1e-7719-4d9f-895c-45829ab6861f	78229f55-a5e7-4d56-80ad-b42a2d22304d	TMO	EQUITY	USD	f3c112c4-b5ac-48b0-9b57-0696c7231261	t
daa3b5a7-d4f3-41f2-8808-fe0070a3f9d5	258bd190-fdf8-4958-8fab-fe6ca772615b	TMSNY	EQUITY	USD	01e14559-5f21-46e7-959d-1609e3346392	t
2330d332-75a0-40ec-9903-f513801b0d65	128f07df-b765-42cb-9420-3ffc8145ecc9	TMUS	EQUITY	USD	b1fc3fff-17d2-46e8-97d1-880d128f3625	t
4b2c7a91-4f46-4300-a32a-adc010ab8525	258bd190-fdf8-4958-8fab-fe6ca772615b	TNGNQ	EQUITY	USD	59dcac31-100e-42ed-a1ca-da7b7f9b5003	t
6195a142-8771-49ff-8023-fc45430a35df	db939731-a169-4b75-b7e3-c5f65b75881a	TNYZF	EQUITY	USD	f4aaca65-07ca-41e7-8cfb-8ec5b6c711ab	t
d40d8db6-7304-4e39-a678-82680c040f4d	258bd190-fdf8-4958-8fab-fe6ca772615b	TOSCF	EQUITY	USD	898ad6c4-22b0-47c6-9d27-4896d584f6e1	t
6d6e0df0-8a94-4e9a-bbe5-f901d876cf6c	fcfd27a1-dbec-4e05-a594-79f64a9ece2d	TPET	EQUITY	USD	6b4c5151-ae52-4844-b4a0-15fba0672a11	t
cb84e634-a043-42c6-8913-0e087313060f	78229f55-a5e7-4d56-80ad-b42a2d22304d	TPL	EQUITY	USD	289894c6-3adb-4bb7-a9d3-5d7632b8c513	t
e2b7ee33-01a0-40ed-be67-8232f1ec0cb6	78229f55-a5e7-4d56-80ad-b42a2d22304d	TPR	EQUITY	USD	afc7b70b-fa2a-4963-8a45-8defe1a97cd2	t
e26d2a93-5011-4ed4-9614-60031378861e	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	TRCK	EQUITY	USD	b8c2f71d-5609-4ace-a5d8-2c935608b3f8	t
c1deecf0-2fa2-497a-a04c-4e8458742cea	78229f55-a5e7-4d56-80ad-b42a2d22304d	TRGP	EQUITY	USD	f1cfbcad-c09c-4875-a235-b32ef873a940	t
4eaef235-54b0-42d8-a695-e6bee86d4a4e	258bd190-fdf8-4958-8fab-fe6ca772615b	TRLM	EQUITY	USD	f6ebae62-8bf1-4ba5-9d2b-458a69d269c7	t
c3559639-194a-4d01-a644-386a37d951b2	128f07df-b765-42cb-9420-3ffc8145ecc9	TRMB	EQUITY	USD	cd5a8e94-974b-4748-a0bc-c59ff0f0efae	t
66c5de16-27cd-481f-b2c5-f73830e1db2b	128f07df-b765-42cb-9420-3ffc8145ecc9	TROW	EQUITY	USD	d759063e-1b20-4893-9c92-0860e535f857	t
71866eac-c795-49b1-9f3d-ef8c70c7fee0	78229f55-a5e7-4d56-80ad-b42a2d22304d	TRV	EQUITY	USD	1f12d0f0-0558-40d9-adcf-c8d0ae41ded3	t
337b2a92-2107-40b9-963a-6e55dac7c5ce	78229f55-a5e7-4d56-80ad-b42a2d22304d	TS	EQUITY	USD	a66bd6b2-f273-447a-b7ea-9180eb67efc8	t
f015c50d-ac9f-467e-90de-df741368d83a	128f07df-b765-42cb-9420-3ffc8145ecc9	TSCO	EQUITY	USD	728a9d82-d715-445c-b96c-014963dbfcf8	t
dd6504a4-6e76-44e9-84b3-73fa3ae56084	128f07df-b765-42cb-9420-3ffc8145ecc9	TSHA	EQUITY	USD	4a6831c4-4709-4c4c-abdb-bd2775e26cac	t
45ce7a1c-0951-482b-a7da-70f8e56512a9	128f07df-b765-42cb-9420-3ffc8145ecc9	TSLA	EQUITY	USD	aaa56f46-da3f-4fb7-bc52-45d509bd5a8e	t
1475a9df-4d13-45a7-ba2a-67072393a1df	78229f55-a5e7-4d56-80ad-b42a2d22304d	TSM	EQUITY	USD	700f7583-c095-438e-9bf6-86c01b87ebb1	t
59a25020-80b7-4398-8b08-0a24360795fb	78229f55-a5e7-4d56-80ad-b42a2d22304d	TSN	EQUITY	USD	9b2e12e2-3fb6-4061-a3e8-c252872c07f4	t
2d825959-1b89-4185-b0bb-dd1e2baf0c3a	db939731-a169-4b75-b7e3-c5f65b75881a	TSNDF	EQUITY	USD	da7c4534-5cd1-4c7d-95b7-309d6118d63f	t
11c94ef9-3455-4f6e-a868-8f9fcc3a9529	a6ad5c71-c962-4662-9a77-f56585b60e82	TSPG	EQUITY	USD	414365d2-1c36-4aa6-b0e6-da6c60d50410	t
764775ce-19d2-4f76-a145-47709e0dc297	258bd190-fdf8-4958-8fab-fe6ca772615b	TSUKY	EQUITY	USD	f943289c-c13d-495f-aefb-4b0b9359fe05	t
ae018c66-c188-4b63-876e-301c152e70c5	78229f55-a5e7-4d56-80ad-b42a2d22304d	TT	EQUITY	USD	9ed1ef03-faac-49ca-ac0d-91330090c11f	t
3985ffda-4fd0-4117-a1c9-b7497f0230fd	d0e72bda-a80b-4248-8822-8282d3b87d08	TTD	EQUITY	USD	712c0913-8ed4-4873-94d8-6a4ea99d6b93	t
07db7dc3-f70e-4d07-bb2e-ae773adaade8	258bd190-fdf8-4958-8fab-fe6ca772615b	TTUUF	EQUITY	USD	b62d05f7-7946-40f4-8fff-c3002abe5b73	t
035a6d87-15bf-47d7-a2f5-d9317e90da09	128f07df-b765-42cb-9420-3ffc8145ecc9	TTW	EQUITY	USD	a70fecda-85c6-494c-add1-1aad3c91680d	t
0355cfa3-4162-4a06-8945-5331df56174f	128f07df-b765-42cb-9420-3ffc8145ecc9	TTWO	EQUITY	USD	c73aeca5-9d03-4b9f-be05-c6394c526f9a	t
8a210b10-eadc-485e-b886-7c504282fef3	78229f55-a5e7-4d56-80ad-b42a2d22304d	TXT	EQUITY	USD	55f1404c-116e-4eba-9da9-6dd432f1d8fc	t
e1282e33-f493-413f-86b9-147efbb78e01	258bd190-fdf8-4958-8fab-fe6ca772615b	TYEKF	EQUITY	USD	df28282e-20a5-4eef-9dd6-afe5e278d7bb	t
e7eb44e0-7ab7-45e2-a476-b7e5333d4d00	78229f55-a5e7-4d56-80ad-b42a2d22304d	TYL	EQUITY	USD	c481c21e-f34b-498f-969b-46a7f1dd960f	t
200e7771-698b-4b92-b767-b7f4e784d407	258bd190-fdf8-4958-8fab-fe6ca772615b	TYPMF	EQUITY	USD	b9154016-6540-485f-a20f-b6109a26f7a1	t
c6b13a15-73be-408f-a12c-eca3ee109b49	a6ad5c71-c962-4662-9a77-f56585b60e82	TZPC	EQUITY	USD	0b59b873-875a-4d3b-a6b9-5058c202da6e	t
d57595e8-fceb-4403-9a2f-8a9cfa2ba4ef	128f07df-b765-42cb-9420-3ffc8145ecc9	UAL	EQUITY	USD	6f16f02d-a41e-4801-8e61-cc89599e3afc	t
d7a4c13c-a9fa-40a6-961d-e89e4af89544	78229f55-a5e7-4d56-80ad-b42a2d22304d	UBER	EQUITY	USD	83c96cea-81da-40c8-84a5-9299df824116	t
62646f64-4b75-4e0e-b50d-0a7c9ed3bdb5	78229f55-a5e7-4d56-80ad-b42a2d22304d	UDR	EQUITY	USD	bd9b360f-77a5-4371-af2f-bf5c91155a9f	t
69c498a8-92cf-49c0-9b6c-be6545c8f819	78229f55-a5e7-4d56-80ad-b42a2d22304d	UHS	EQUITY	USD	aeda443b-92c9-49b5-8296-dc2f761ba398	t
27935768-7c47-4c8b-baf6-88d3d8736fa0	78229f55-a5e7-4d56-80ad-b42a2d22304d	UL	EQUITY	USD	740afc60-a9af-4c2a-b24a-13f795398b44	t
83b18e22-a4cb-4ab9-b29c-9af8f02648ae	128f07df-b765-42cb-9420-3ffc8145ecc9	ULTA	EQUITY	USD	ed1cc8fb-ed85-4aac-8842-b2069d80851c	t
1e3470fa-cf5d-4f01-9723-a4634743e470	258bd190-fdf8-4958-8fab-fe6ca772615b	UNDR	EQUITY	USD	a7d3640d-dd96-4362-9e5d-7eda91383af4	t
2a2d8855-3c71-4f0d-91b9-3321501a08ab	78229f55-a5e7-4d56-80ad-b42a2d22304d	UNH	EQUITY	USD	e83fdd45-b181-4041-852a-8e409f9d531a	t
e00407fe-6303-41fd-bd44-2a443be9b638	78229f55-a5e7-4d56-80ad-b42a2d22304d	UNP	EQUITY	USD	aabdc7dd-ac3d-47bb-9685-bb8cfc20a7a1	t
c593634f-1bc2-415f-bafe-0be399f82b99	78229f55-a5e7-4d56-80ad-b42a2d22304d	UPS	EQUITY	USD	f66a854f-b54b-4c70-8ea1-9e19b719de4e	t
ff4da867-ee34-4f5b-9c4d-5de9e35d438d	78229f55-a5e7-4d56-80ad-b42a2d22304d	URI	EQUITY	USD	fff89380-45ef-42b5-b95a-b0223afe0b19	t
cd13ca68-338d-4892-b8f4-8c1f16840b1d	78229f55-a5e7-4d56-80ad-b42a2d22304d	USB	EQUITY	USD	6ef16c0a-5e35-4d3e-8e64-67b5b7737c05	t
500fa2f8-03e0-41f2-a010-e2f8a9a2b534	2d45ddda-336b-420b-9e1b-3f16fcd571f8	USDE	EQUITY	USD	423cd637-5d2c-4252-9c0c-a0674dad15b8	t
1aec77e3-8d07-453a-b960-967d70aae684	2d45ddda-336b-420b-9e1b-3f16fcd571f8	UZX	EQUITY	USD	2eeb447c-4220-4d0c-a9c5-9bd3d7358266	t
1e5d062d-10f2-429a-ac3e-9907f8d35832	78229f55-a5e7-4d56-80ad-b42a2d22304d	V	EQUITY	USD	29c91884-0df3-46bf-936e-a3b8ee643628	t
82704336-b75f-4bc2-891e-84e743bcfde4	258bd190-fdf8-4958-8fab-fe6ca772615b	VACBF	EQUITY	USD	ddbd161e-be05-427d-bf88-f6f148384b7d	t
d059777c-92a4-46ef-9a5d-a83180582214	78229f55-a5e7-4d56-80ad-b42a2d22304d	VCV	EQUITY	USD	60833127-62ba-403b-aa99-d286a9f9a821	t
90fde68f-a3dc-4942-93cd-7e0ca1dbde02	78229f55-a5e7-4d56-80ad-b42a2d22304d	VEEV	EQUITY	USD	8b2576b1-a952-4ec5-9b64-c5b558d05044	t
f2a24632-172a-491a-a214-7467537b3b5a	258bd190-fdf8-4958-8fab-fe6ca772615b	VEMLF	EQUITY	USD	d0dede2f-0c65-42e1-b237-a9079dfefce4	t
4f396cf8-72f6-444d-ae6e-7ef9500e6ca8	78229f55-a5e7-4d56-80ad-b42a2d22304d	VICI	EQUITY	USD	119b2837-7f0e-4175-9798-eedfd52a5a53	t
6ab1010e-596f-4846-851a-54a066cf67af	78229f55-a5e7-4d56-80ad-b42a2d22304d	VIV	EQUITY	USD	aa9481a8-82c9-46f2-88e1-d80a39164652	t
75ed246e-678f-4980-bb8b-c9b350fb041d	db939731-a169-4b75-b7e3-c5f65b75881a	VLNT	EQUITY	USD	0e86e985-052f-49e8-bda5-82b7a9e17c37	t
3650e859-96cb-4232-9131-227fcf782cca	78229f55-a5e7-4d56-80ad-b42a2d22304d	VLO	EQUITY	USD	b5e9ea56-ab11-4062-b073-3558c8de499e	t
0c6fa0ce-6adc-4d99-b87a-00a4364ed53c	78229f55-a5e7-4d56-80ad-b42a2d22304d	VLTO	EQUITY	USD	7983665b-128c-452d-929f-f748e1dfeaf0	t
5e734687-26ea-47e3-bf7e-e2464b6943b4	78229f55-a5e7-4d56-80ad-b42a2d22304d	VMC	EQUITY	USD	40d4f1ac-d26d-4fd3-b5a7-d00cee60ba42	t
6fa31b63-5171-493e-a894-53ae9400273d	258bd190-fdf8-4958-8fab-fe6ca772615b	VNRFY	EQUITY	USD	e963b548-e3f6-4024-980e-453197577944	t
f95f58eb-8a53-414b-8855-c5eb6c9dba8b	258bd190-fdf8-4958-8fab-fe6ca772615b	VNTRF	EQUITY	USD	79bc588a-0ebb-4989-a50b-e9dc5a907b35	t
93dc6cf7-c7c8-477c-8540-b89991a12ded	128f07df-b765-42cb-9420-3ffc8145ecc9	VOD	EQUITY	USD	b5b14755-c7fa-434f-bf06-357c8d65097e	t
deaee5ba-5da4-456b-949a-277c76027d37	258bd190-fdf8-4958-8fab-fe6ca772615b	VOLVF	EQUITY	USD	b9288812-fa7e-43cc-835c-bd843f9ffdec	t
4b722f48-b748-474a-9535-838b17c34245	258bd190-fdf8-4958-8fab-fe6ca772615b	VOSSY	EQUITY	USD	e70d38dd-096d-4b4f-a68d-0290c0585a6d	t
73bab7fc-bd21-4ed7-814a-53a4cdf810e2	2d45ddda-336b-420b-9e1b-3f16fcd571f8	VRRM	EQUITY	USD	a1472311-4cba-4072-94a5-2f6e3a263042	t
7668b8cf-da2e-4e2c-920e-6784e9b291ff	128f07df-b765-42cb-9420-3ffc8145ecc9	VRSK	EQUITY	USD	e1a40698-0bb3-4e7a-96e8-d932b0ef8920	t
0ef90599-d71d-4af0-b111-c17cbc865b46	128f07df-b765-42cb-9420-3ffc8145ecc9	VRSN	EQUITY	USD	859d2fcd-6c1d-4203-91fe-1639aaf36287	t
a5730754-1a32-4cda-bd3b-7983223aa561	78229f55-a5e7-4d56-80ad-b42a2d22304d	VRT	EQUITY	USD	61da3a50-94bc-4ea5-971b-23e455660e91	t
4c132868-5770-4954-bc30-2ebe5427b743	128f07df-b765-42cb-9420-3ffc8145ecc9	VRTX	EQUITY	USD	d547bfd1-73fb-45e3-9b24-ec9d34c34fe7	t
0ea0412f-586d-4bff-ad70-42fe3b2ccc69	258bd190-fdf8-4958-8fab-fe6ca772615b	VRVR	EQUITY	USD	08cb61dd-acc1-421b-9c7e-d470ba731eef	t
3f664b58-d6fd-45e4-bf3a-39cb8517fdbb	78229f55-a5e7-4d56-80ad-b42a2d22304d	VST	EQUITY	USD	cfe7d3bc-5747-4cbb-ac2c-f330c402e160	t
69656b4f-0b22-41bd-9738-942d0c5b48f3	258bd190-fdf8-4958-8fab-fe6ca772615b	VTEPF	EQUITY	USD	9dca3420-f660-477c-8099-8031089e91ee	t
043f8543-2b98-4656-9775-4147ac1d80b3	78229f55-a5e7-4d56-80ad-b42a2d22304d	VTR	EQUITY	USD	69adbfb2-ff69-41de-9013-b576e6125f31	t
7c2570b6-3351-4d4c-bd03-c8ddc10f2fdc	128f07df-b765-42cb-9420-3ffc8145ecc9	VTRS	EQUITY	USD	33fd8381-8c62-4b8f-817a-7aace1a13bfb	t
81dfbbed-b56e-44bf-b46b-a5bb84968160	258bd190-fdf8-4958-8fab-fe6ca772615b	VTYMF	EQUITY	USD	40b2e962-f2dc-40bc-bdbc-402d57874d52	t
11dac74c-518b-4e4e-bedc-16f06c60925f	78229f55-a5e7-4d56-80ad-b42a2d22304d	VYX	EQUITY	USD	e56bd145-1df7-4788-b7c4-91924e8e3052	t
55fc2396-da05-4b6f-a083-56d10045bb1e	78229f55-a5e7-4d56-80ad-b42a2d22304d	VZ	EQUITY	USD	05c0d404-c15d-4742-846c-25b46c9d0809	t
db64d823-721f-4a9e-8501-a155a292e147	7748d5ad-dd5e-4e44-b774-2f71cafc93c8	VZTCF	EQUITY	USD	2c13c95e-845b-4f8c-ba48-9554227b6b51	t
6776861f-26f7-494e-b4c2-72495a6bcc82	78229f55-a5e7-4d56-80ad-b42a2d22304d	WAB	EQUITY	USD	9149a09e-ae66-45d6-b0c1-f6a4dc7327fa	t
ca500aa7-5d98-44d3-83d8-a9b6cdeeaf3a	78229f55-a5e7-4d56-80ad-b42a2d22304d	WAL	EQUITY	USD	6270657d-6511-48c0-a06c-88146c7f1799	t
e90a1c6b-6675-4134-83b6-d64d8201f47b	78229f55-a5e7-4d56-80ad-b42a2d22304d	WAT	EQUITY	USD	3b82e695-ce15-4717-a924-6ab26b95cbdb	t
7703c606-b4ab-4553-8853-2e07d99094ef	128f07df-b765-42cb-9420-3ffc8145ecc9	WBD	EQUITY	USD	120b10d1-e552-41da-aac3-b2f1137a9d94	t
c9720f5e-94d8-4ed5-b631-26e9a335b07a	258bd190-fdf8-4958-8fab-fe6ca772615b	WBRE	EQUITY	USD	6b15d659-a83d-461f-9c4c-0c896b20dd94	t
3de45820-8b53-4a97-90be-3533483c192a	258bd190-fdf8-4958-8fab-fe6ca772615b	WCUI	EQUITY	USD	3877c583-3b85-423e-986a-0f2488135c09	t
80590b3f-c6df-4c88-96cc-6d6de24a6241	128f07df-b765-42cb-9420-3ffc8145ecc9	WDAY	EQUITY	USD	35ff6d94-3ef1-44a5-81e4-ee3e71d77f5c	t
9b481d9a-2c42-4524-8ead-5c24f9c0f4d7	128f07df-b765-42cb-9420-3ffc8145ecc9	WDC	EQUITY	USD	5f477299-136d-49db-a569-f16bbb18a246	t
d52102cc-0e1e-4862-b5cc-9bce9de9dfc8	78229f55-a5e7-4d56-80ad-b42a2d22304d	WEC	EQUITY	USD	79fa7a57-56b2-4cb3-9e89-e8dad841d622	t
c94b2eb4-ff08-4b4a-8492-064136e610b1	78229f55-a5e7-4d56-80ad-b42a2d22304d	WELL	EQUITY	USD	e8bd15d7-314a-4488-8566-16e4f88e3515	t
b02e9780-1f5e-4f61-a4c1-212c3f3f9f3d	db939731-a169-4b75-b7e3-c5f65b75881a	WEXPF	EQUITY	USD	bcb695cc-d503-4bfc-a418-5d2ffd7c388c	t
8c6bd289-797d-47ad-a6d0-d168a82d0773	78229f55-a5e7-4d56-80ad-b42a2d22304d	WFC	EQUITY	USD	23bc3b74-5bb8-4161-b627-cf32ba26d4de	t
3dd2d0dc-fe4a-4441-bb3e-6af06d228183	78229f55-a5e7-4d56-80ad-b42a2d22304d	WGO	EQUITY	USD	2238d195-240b-4fd7-8659-1244f51d5fc6	t
7b144cc7-78fe-439d-a791-647488eb659f	78229f55-a5e7-4d56-80ad-b42a2d22304d	WM	EQUITY	USD	a7c1d343-1af2-487a-abc1-ba76dfe0899e	t
7d211a2e-9f95-432b-b245-435d06a84dde	78229f55-a5e7-4d56-80ad-b42a2d22304d	WMB	EQUITY	USD	493eae06-dc9a-484e-9e1c-cf3fc6393940	t
bb100883-0ee7-431a-ae2f-759ad0bf48de	78229f55-a5e7-4d56-80ad-b42a2d22304d	WMK	EQUITY	USD	2eeabb7e-273e-4536-9c23-322f2a642201	t
4c026759-42a0-49a3-ad16-f6cf8ed9b8b6	db939731-a169-4b75-b7e3-c5f65b75881a	WPNTF	EQUITY	USD	ffbe37c2-7d0f-404e-a325-e1d18bc38932	t
0eb083bf-cce3-40f6-b0ae-bf7c16d518aa	78229f55-a5e7-4d56-80ad-b42a2d22304d	WRB	EQUITY	USD	46941645-121b-4858-adc7-f136ca19c309	t
378f1f0f-ff16-40ff-bdc1-6d5588244ba4	258bd190-fdf8-4958-8fab-fe6ca772615b	WRTBF	EQUITY	USD	f03290fb-77e3-40c1-8aee-a18c71588a78	t
89af3dca-f7be-46d6-be7c-8171d0a022d7	78229f55-a5e7-4d56-80ad-b42a2d22304d	WSM	EQUITY	USD	b93e9c97-1a8f-448f-9a33-11a0cf6b21e0	t
37da9d5e-96a2-4036-9241-2973929c4cda	258bd190-fdf8-4958-8fab-fe6ca772615b	WSPCF	EQUITY	USD	7e3287b9-2a33-48c9-b55d-961e29d99336	t
2fbf871d-eeb8-4bc6-968b-8f6dd0738c72	78229f55-a5e7-4d56-80ad-b42a2d22304d	WST	EQUITY	USD	c9de6c90-374f-45fc-be2d-cef4e6e5d536	t
ee27975e-3cec-48da-982b-c4c682ed3e6b	128f07df-b765-42cb-9420-3ffc8145ecc9	WTW	EQUITY	USD	d0828f58-9c69-440c-b653-7ee2fce7260e	t
5d1dad00-bd54-49be-bd45-62232a7d1a97	d0e72bda-a80b-4248-8822-8282d3b87d08	WW	EQUITY	USD	992e8bf4-a95e-4015-b50d-1be4a84a6230	t
1b3c0be3-facf-4b60-a775-991eb7411bf4	258bd190-fdf8-4958-8fab-fe6ca772615b	WXIBF	EQUITY	USD	47b09bf0-d551-450f-86c4-1416621622cd	t
1dfd5df2-6f23-401c-a63c-dae6eebf82cf	78229f55-a5e7-4d56-80ad-b42a2d22304d	WY	EQUITY	USD	f1ac2252-bddd-4417-8f67-6c7f7c91bdc7	t
8c83e82e-afb6-4bf0-953c-c027add48ee7	128f07df-b765-42cb-9420-3ffc8145ecc9	WYNN	EQUITY	USD	a9adba6c-d9eb-4b39-b120-b52e0d1900e6	t
09a80f47-c648-4532-930f-6eb514d65709	128f07df-b765-42cb-9420-3ffc8145ecc9	XEL	EQUITY	USD	c643dd1c-32fc-484f-ac5c-c57a9f59f5b7	t
4e871570-c126-40a9-b199-bc2cf0c154b7	d0e72bda-a80b-4248-8822-8282d3b87d08	XLAB	EQUITY	USD	b17c76c7-68bb-4d3d-b56a-72592f53637c	t
b77bf00f-3045-4da5-bf02-94331c3283b9	128f07df-b765-42cb-9420-3ffc8145ecc9	XLM	EQUITY	USD	575e8cae-09ac-4e44-87a9-bd46899458a0	t
e5bf651a-4d6d-4823-8809-aedc88463b91	78229f55-a5e7-4d56-80ad-b42a2d22304d	XOM	EQUITY	USD	586be81a-67eb-464e-afc1-02a9f4fe8943	t
b2921eb2-988d-4f7c-b78c-b1c3961d009b	78229f55-a5e7-4d56-80ad-b42a2d22304d	XRN	EQUITY	USD	15e5434c-f91d-4873-bf48-676fcd5a0d84	t
08e7898d-b658-449a-b30b-7d4eff934785	a6ad5c71-c962-4662-9a77-f56585b60e82	XTPT	EQUITY	USD	9748abe5-a063-4723-a2a5-44964c950c1e	t
58716b7c-47b5-4c09-8d25-2b55ae0ee62f	78229f55-a5e7-4d56-80ad-b42a2d22304d	XYL	EQUITY	USD	8f41ebd6-2a34-460f-959c-71813df0879d	t
4911d622-9a80-4c71-9acd-5b2ee6b3ae86	78229f55-a5e7-4d56-80ad-b42a2d22304d	XYZ	EQUITY	USD	6bfd95d3-1fa0-470a-806b-94a45526642a	t
99f1f944-836b-459d-a9a7-e30f07cbf6e2	78229f55-a5e7-4d56-80ad-b42a2d22304d	YSS	EQUITY	USD	ab1263d5-95ea-4b4e-9e92-9cffc8e16d93	t
4ae8ec4d-899f-4a02-912f-f512718f6ce1	78229f55-a5e7-4d56-80ad-b42a2d22304d	YUM	EQUITY	USD	62b084b5-ecdf-46bb-b2e5-b30250aded82	t
26e6f399-8f1a-4817-8d03-4504d9467e84	2d45ddda-336b-420b-9e1b-3f16fcd571f8	YYAI	EQUITY	USD	cd824191-6704-4e58-bc83-3771a0cf99c3	t
e8b7cdca-d59a-422b-86d7-790ebebfb01d	d0e72bda-a80b-4248-8822-8282d3b87d08	ZAZZT	EQUITY	USD	8a1cfc5e-4677-4933-bd25-a9c7a653b0cf	t
3879e5cf-7ed9-4930-83f3-b707691adc7f	78229f55-a5e7-4d56-80ad-b42a2d22304d	ZBH	EQUITY	USD	fc4fa0c1-2a03-4610-8d75-4bf325453ae0	t
555970d1-6400-486e-b48c-276830b348f9	128f07df-b765-42cb-9420-3ffc8145ecc9	ZBRA	EQUITY	USD	56c945d5-6c68-48c6-84e2-aa0aeaa9c397	t
d7322aa5-a815-42e5-8b75-b050c1109bc1	128f07df-b765-42cb-9420-3ffc8145ecc9	ZD	EQUITY	USD	b54c37c3-9f0d-46f8-841b-18c26ec0e427	t
049c0a5f-c29d-4ce8-94e0-4dd7982c245e	258bd190-fdf8-4958-8fab-fe6ca772615b	ZHIXF	EQUITY	USD	26b9ba94-9db5-4626-ab87-fb002611b234	t
aebb6d2f-6c53-4144-ba4f-4592b760b2d1	258bd190-fdf8-4958-8fab-fe6ca772615b	ZMSPF	EQUITY	USD	a3db463c-e369-47b9-b4d7-99f5e4142214	t
a9a4095c-af89-43a0-9777-233cebd65fce	258bd190-fdf8-4958-8fab-fe6ca772615b	ZNKKY	EQUITY	USD	60075c71-f5f9-40da-99af-43ab059b3ad9	t
aeb46db0-7270-4b3b-9ea5-3bc97618aa9e	258bd190-fdf8-4958-8fab-fe6ca772615b	ZSHGY	EQUITY	USD	b595a90a-9aad-463a-91df-c34edbbe4a36	t
87c77778-47f3-4c6e-a690-9e757f64b193	78229f55-a5e7-4d56-80ad-b42a2d22304d	ZTS	EQUITY	USD	74c209d8-54e8-412e-8dc9-64a3d8efc50f	t
5638d873-3de2-4188-87f8-f61a61662831	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	AAA	ETF	USD	5ef2ff52-cec3-49fe-a331-6f3da3ad10b4	t
8efb6fc7-c974-4f0a-8a0f-5c281c75f2cf	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	ACYQ	ETF	USD	a1d51227-b2e0-47c2-b1fb-0dcd1cbc5550	t
2ba934bf-f893-4675-95b5-fb27d7cdd3f5	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	AGG	ETF	USD	374f5cbd-c8a1-4e3b-88a1-bfad45beccd9	t
63af1650-aebf-4cb8-9e3f-325a6ea7bf88	258bd190-fdf8-4958-8fab-fe6ca772615b	AHOAS	ETF	USD	2b96dcac-cc51-4bed-a814-3ada075582ae	t
80e1662b-9266-44cf-bbe8-2afab1d1b97a	258bd190-fdf8-4958-8fab-fe6ca772615b	AHRFS	ETF	USD	d97111c8-b433-4c0e-b6b3-77c0a24afad5	t
26bf3a48-4ca6-4d11-b8dc-1546e31497dd	258bd190-fdf8-4958-8fab-fe6ca772615b	AHWVS	ETF	USD	2b96dcac-cc51-4bed-a814-3ada075582ae	t
7ca1c3f2-9529-42d6-9c37-2188b745d5ad	d0e72bda-a80b-4248-8822-8282d3b87d08	AMA	ETF	USD	50ebbb9b-f3a6-44be-91b0-3ff21155f249	t
e5164f40-749b-4b75-a045-8e59f5e99a22	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	APCB	ETF	USD	d68899bd-a672-4c9a-9d9f-a2061dc543e0	t
eac0977a-9895-4c6e-affd-06baf2ebb499	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	APHU	ETF	USD	c7beb44c-5206-410e-9864-32bba70b131f	t
a1cc7b4b-80bb-4f28-9cd7-b28bcf2215b9	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	APMU	ETF	USD	cb1c3fe7-72ff-4742-92d2-8f6d11eb3063	t
f3d51a9e-17bb-480c-b096-76eab981b659	258bd190-fdf8-4958-8fab-fe6ca772615b	ARVUS	ETF	USD	d97111c8-b433-4c0e-b6b3-77c0a24afad5	t
72643d5d-7d3e-4ce8-9098-5b540ea59f38	258bd190-fdf8-4958-8fab-fe6ca772615b	BCYIF	ETF	USD	eb901fea-3bcb-4761-a2d0-6ce6aeb0f1f7	t
668d5506-925b-462d-abbc-587b297f5bff	d0e72bda-a80b-4248-8822-8282d3b87d08	BHDG	ETF	USD	ff75d580-957d-44af-a18e-53b2dc7ccaef	t
2c7207ac-9be6-4640-a3e1-d43074771944	258bd190-fdf8-4958-8fab-fe6ca772615b	BLEVF	ETF	USD	e79fdf75-8e4f-4ef3-a8d8-67935104fcc8	t
bc00d2ca-c1d4-4d76-9189-37d0291dd936	d0e72bda-a80b-4248-8822-8282d3b87d08	BND	ETF	USD	eeccbe75-a800-401c-9d7d-c458f7b274f8	t
c715e8cf-f1b5-4664-89cf-01eae98b77d6	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	BPH	ETF	USD	78bfe507-eae3-4144-8dfc-25a0acdefdef	t
7ac83b56-48f7-4df9-8afc-ea9038e70df1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	BTC	ETF	USD	85a90889-2724-4594-a5d1-1428203ca5a6	t
9add358e-55e9-47ce-ac5e-5a059a8e0c7c	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	BUIL	ETF	USD	fb27138d-e710-4eb5-85ff-ba33b9a2ff3a	t
b814fdeb-b3c8-424a-b7f3-1ba492290c32	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	BWET	ETF	USD	221317f3-eead-41a9-9faf-4b16e326bc4d	t
0369d30f-32c8-415d-85ea-3f6ac4008688	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	CATG	ETF	USD	95b2027b-d436-41fa-9bbd-403b79ea1db0	t
7f522083-fed2-4658-ac27-54d2804685e3	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	CBRZ	ETF	USD	b3224121-c599-49bc-9955-1eb120e0bc08	t
eddbe6a8-9cbf-4ea8-8b96-83310598533a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	CGGO	ETF	USD	6899d90f-3ee6-4b19-acfe-eb8d4c6f4be1	t
15b77be2-8988-49ef-a6eb-8190704d7cb8	258bd190-fdf8-4958-8fab-fe6ca772615b	CLYAF	ETF	USD	6f1834ad-5a07-4b68-b99e-54376253358a	t
87307e2e-cbe7-48a1-8f0a-182f88138123	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	CNYA	ETF	USD	5c3bf510-bf59-4739-93ab-3cc7307eb76e	t
65783c9b-90c8-4215-9d09-87cb4a8bdac5	258bd190-fdf8-4958-8fab-fe6ca772615b	COXGF	ETF	USD	3ed816e5-7f6c-4b3b-aad6-ffdb053f4365	t
b6542a85-cdb7-4514-9260-1f4cf0d5ecd7	d0e72bda-a80b-4248-8822-8282d3b87d08	CSCL	ETF	USD	dbb90bed-0691-430a-b299-ab2be1d97925	t
29ce2eea-5167-4dc8-9c2b-c56c2696e7a8	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	CSRA	ETF	USD	fbb1d669-8de7-4f1e-8275-c3ba92ef8ace	t
675fb10e-c278-4e37-8146-acd0f0f5422c	258bd190-fdf8-4958-8fab-fe6ca772615b	CTFTS	ETF	USD	6b67df4a-39fa-46ed-b5a3-a7dae9aa76b9	t
107e245e-8844-46e7-8c6c-bec0d1324cff	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	DIA	ETF	USD	ffb3803c-e8be-4f4c-8727-2cf50e6e1852	t
d1d2086f-93eb-44d0-8f19-15bd5b4c2c2c	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	DIV	ETF	USD	4e9b2ce4-79cd-4884-b48d-44c011bc6a60	t
77a160ec-085f-4fb9-beba-4fad7aee0ade	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	DJIA	ETF	USD	c6d1da8d-ed64-4b04-ba25-b4d07fcffa75	t
0a83ff7e-fbf3-46e6-8427-13382eb77917	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	DQSE	ETF	USD	3804b847-bc3e-4cff-a7ec-ff9b1300e903	t
faabafdc-a91e-4a91-9694-f4d4ea4505e1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EDGQ	ETF	USD	06547733-d4bd-4c22-be4f-3f4eb6a02572	t
c1a84fb2-06e1-4ea5-af2b-d89fe0ebd7b5	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EEM	ETF	USD	584075a9-6f5b-48e2-a868-f7be71aec1c7	t
0cbfd94f-f712-4e98-a017-4c10910f2f8a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EEMX	ETF	USD	e87263a0-2adb-4fa5-8aa2-091308d885e0	t
761470ea-0df8-436c-b13b-67243f398625	258bd190-fdf8-4958-8fab-fe6ca772615b	EFNCF	ETF	USD	8903be99-1841-41e6-a92e-a3b8a889d1e3	t
b49501fb-c96a-4b60-be85-b23207973fb0	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EMDM	ETF	USD	6bca09d7-f753-4b5d-9c6e-d064515c870e	t
a0126da3-f891-4a8a-b381-ba5daeffe373	d0e72bda-a80b-4248-8822-8282d3b87d08	ENHE	ETF	USD	61371750-3032-425b-be70-9f6929de2381	t
9e220696-0fc2-44d6-98f3-049f13ad4da1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EPV	ETF	USD	b2934fc1-4785-45fc-b80b-2b9ce00fa7ed	t
98f3e452-e8f7-40da-a946-3fdf6e2ec9f5	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	ETH	ETF	USD	152ed91d-2447-49cc-850a-baa6ed6fedcd	t
76731784-faf3-41d6-ba01-aeee12b69753	258bd190-fdf8-4958-8fab-fe6ca772615b	EVSO	ETF	USD	a4219597-ceb0-4101-a92f-f3b4f43ead2b	t
2439b215-d3e7-4e30-a9c0-5af259815ce6	d0e72bda-a80b-4248-8822-8282d3b87d08	EVYM	ETF	USD	7106b849-8700-4c76-aa1c-02a8b59a5f67	t
893dbec8-3177-4d48-ac4e-da3e000e8779	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EWV	ETF	USD	37a87b4e-d197-4f89-abe0-9fd8f431ebf6	t
bbdfc6ed-480e-4ef9-aa2e-cdad0ab8c4d5	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	EWY	ETF	USD	45226f57-b07d-4560-8d03-d5724a7fa67a	t
2dc0ee10-1ecd-44b1-82e4-3bae20779a1a	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	FBX	ETF	USD	7dcd5f99-f01a-45a3-beaf-7995aa516210	t
e76284f4-fb4b-4ade-b6d3-f2b96deed284	d0e72bda-a80b-4248-8822-8282d3b87d08	FEMB	ETF	USD	c5899a3c-d1bb-4019-894b-f9e511233c8d	t
3d1e5cc5-f21e-4d22-af4a-16ff6a7148a0	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	FENI	ETF	USD	8fd3d00f-fd5b-4504-8973-fbb086b71fc1	t
927ff396-6f7b-4b1c-8d7c-fa3b934e593d	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	FLRG	ETF	USD	ebd79fb5-90f6-4f8e-b7a0-23445d281e3b	t
cdec6d9c-1c2c-4b67-a93a-67d7820218c1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	FLUD	ETF	USD	7b21d689-094b-439d-a7ff-c7ad009a3c89	t
3f841e16-40e3-4fe9-932b-f2197efae4c7	d0e72bda-a80b-4248-8822-8282d3b87d08	FMHI	ETF	USD	d28a4dc4-842e-4853-b8e2-95d5765defa6	t
9da5b691-df6e-40d8-a883-d495489cf828	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	FXY	ETF	USD	64cf367c-8737-471d-b216-d075f34b101d	t
24ecb6c2-f99f-4389-9e7f-69c68dc5926e	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	GLD	ETF	USD	244f0feb-6be0-4a1b-aa65-072216344ac0	t
d4d67921-d815-46e6-8b67-7d2d1d8f046e	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	GLDN	ETF	USD	dc8d083f-d117-4995-bbdf-a7b1fe29fe7b	t
48207769-45cc-4042-91d4-6203ae6f6a73	e9ee4bb9-214e-4d72-90a1-d4a3879aa4da	GLOBX	ETF	USD	f44096b4-b2c4-4e18-b323-60d88843cecd	t
237ceeb2-e5f1-4c14-8d81-d488fc9af1de	d0e72bda-a80b-4248-8822-8282d3b87d08	GLWG	ETF	USD	4bb72682-c309-4bb0-ad61-d9c28bc03e16	t
ca9a358f-c090-4086-9a3a-0c14ef7818b9	258bd190-fdf8-4958-8fab-fe6ca772615b	GRDOS	ETF	USD	16e07ce0-eb65-42c6-a1ef-a33ac7468ac7	t
c856769e-424b-46aa-b883-ca927628abad	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	HELX	ETF	USD	35e19261-e66d-45bf-9150-f66d6841f80b	t
ac7be0b5-96ac-4c73-a94a-243fe3f99f92	d0e72bda-a80b-4248-8822-8282d3b87d08	HEQQ	ETF	USD	267a3358-0d9b-4e8e-a8af-1d53395633b8	t
c1f1f48a-54aa-4aa6-89cc-362d562ff4f4	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	HJUN	ETF	USD	76b50e05-3ef1-4561-98ac-edf54a52be1e	t
c62ce87b-0d81-4a3a-b40e-851ff7b746f3	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	HSBH	ETF	USD	cc9d5ceb-ebfa-42a1-b19e-07a79683c179	t
405568ca-c262-4572-9335-a5a48d7b6fb7	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	HXA	ETF	USD	24989b55-95ed-4d77-b935-9a32fc731fdc	t
5a3ef1c3-ae25-4eaa-805f-ce5a27506976	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	IBDZ	ETF	USD	d90c2f38-1a10-47cb-bc43-1ea4e247192b	t
adb6d93e-4542-400a-9720-c97f4a1a00c0	d0e72bda-a80b-4248-8822-8282d3b87d08	IBIT	ETF	USD	b2e8e9a3-2fa7-4083-a03f-d2d908e4d995	t
f373078d-e84f-4d0f-80ce-f5a091c3de17	d0e72bda-a80b-4248-8822-8282d3b87d08	IDVY	ETF	USD	9dfc1157-af4e-4dfd-b76e-04acf6acb8ec	t
616a474d-0d2e-4ca5-91cf-02862203f80c	d0e72bda-a80b-4248-8822-8282d3b87d08	IEF	ETF	USD	5411d923-7b3b-4e89-a51c-36600e92b214	t
e455d0f4-f8eb-497f-977f-7327ae866329	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	IFLN	ETF	USD	5c0037f4-ef57-458d-8218-f4d0349c719e	t
2d577e41-d7fe-4adf-a584-06330dc95620	d0e72bda-a80b-4248-8822-8282d3b87d08	IFV	ETF	USD	efe13d67-cada-40ea-acad-1efe01b30274	t
a61a7483-e516-43f7-ad82-b22598369c94	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	IJK	ETF	USD	675faf15-a387-4b54-a249-d0d76e113560	t
883b45df-495f-4eb9-8687-2c42ab32c17a	7afb80cc-cbef-4c33-bafc-fa24ad5388c4	IN	ETF	USD	f7a7657b-a638-4476-a38b-b65ec3976490	t
c12edede-a0df-43ea-9160-e3153d09dd12	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	INT	ETF	USD	4733a8fe-e755-4302-8616-b67cd5a2414a	t
3d93a7bc-6156-4e61-92a7-659fc951d6e9	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	INTL	ETF	USD	18b11ebd-b015-4673-8470-cd39c801c42f	t
cf7620db-4b1b-4985-918e-afc0245f2ed8	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	ISWN	ETF	USD	f6686489-e2bd-4c8e-9320-800e4769a92e	t
f53549d9-40a5-444d-9215-10b5a0f2680f	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	ITDH	ETF	USD	3bb23f6b-2135-4792-a429-cf032d38f611	t
cd12a432-7622-4609-be9e-1cb53e238181	258bd190-fdf8-4958-8fab-fe6ca772615b	IVGAF	ETF	USD	9a2454b7-0a78-40e4-a64a-ef6dc3c6bbb7	t
4a7ed00b-50da-4bbf-a037-cdd3817a99a9	258bd190-fdf8-4958-8fab-fe6ca772615b	IVPEF	ETF	USD	2812b9fa-8959-4733-851a-ff5e92f7bd3c	t
6d4072e9-e112-4211-abd8-6f8cc789393c	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	IWM	ETF	USD	fe63acf1-3660-4d3a-a50f-eea17cb76ce7	t
9c84cfdc-3128-4a02-9c77-3e0eb5631b4f	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	JADE	ETF	USD	16483b84-2236-42a4-aef6-598c659487be	t
a79bd5b8-f2d4-45d6-906c-444dc9008112	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	JDST	ETF	USD	e435005f-8ebf-4bde-badc-9a9f00f3ff22	t
d316e5fc-53a2-4ecc-8ca5-e7184f76acfb	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	JEPI	ETF	USD	43a21abc-3705-400a-9080-a23369f7455d	t
fc79a733-da48-4efa-94c3-4932f291b51a	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	JOBX	ETF	USD	7ac64b99-4e95-4442-ac81-6bbd76370dd4	t
62ea695e-b7ea-4d0e-a69c-991df248b4f1	d0e72bda-a80b-4248-8822-8282d3b87d08	JPY	ETF	USD	29a269b9-9d19-4c49-ba05-285b1d162c63	t
718c6c0e-82b9-4c3a-a096-65fb524f9075	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	LDRI	ETF	USD	06ed1e57-d7a0-43a9-b7a2-994b17af5148	t
a47a45f7-bd5c-446a-8138-9ede6cca3e5f	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	LIBD	ETF	USD	743474f1-c5f9-4bc4-b746-e75646102490	t
e538b2e8-87d1-4f16-bff4-a1347fd6a81d	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	LITZ	ETF	USD	18c64a0b-a06c-4b57-adf2-4653942eb1b9	t
881a02aa-a445-4079-8ba6-eed044068923	d0e72bda-a80b-4248-8822-8282d3b87d08	LOTI	ETF	USD	79e37c1e-af49-4f24-bbad-c034fb84800a	t
4a132c64-432f-408e-9740-4dfd6e8c4d13	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	LSAF	ETF	USD	a0f74457-661e-4df5-acea-3ac61cf3f242	t
78b9e5c0-e26e-481f-a068-d5da9bc21dc5	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	LSEQ	ETF	USD	892f5f0f-2b88-4be6-acb1-ef27ee180c51	t
deb2572e-6299-44b5-9f2d-f62ac22f3fbd	258bd190-fdf8-4958-8fab-fe6ca772615b	MTWIS	ETF	USD	7121b71f-ca91-40c5-b10f-004199b3c5c1	t
bd5f6764-daec-4876-9ada-cf4e0aad740d	258bd190-fdf8-4958-8fab-fe6ca772615b	MTWMS	ETF	USD	a2bbc106-cf09-4a8b-9a69-ca5e42caa1c8	t
03dd4749-0755-48cd-b2c4-9229bb2b24c6	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	MUNG	ETF	USD	c1b73fb7-9e30-43e8-93af-b4ededc8efb2	t
96e0b0cd-a113-4e35-a616-5463f2ef0105	258bd190-fdf8-4958-8fab-fe6ca772615b	MWKHS	ETF	USD	02f59924-240f-4d91-a20a-465ab9956f22	t
6b579984-094d-47d3-ac11-26e4860c7f7d	258bd190-fdf8-4958-8fab-fe6ca772615b	MWTES	ETF	USD	d59b8724-de03-4ca2-aafa-89007160597f	t
6c027bf5-957e-4bd1-976c-f91138c79abe	d0e72bda-a80b-4248-8822-8282d3b87d08	NBIG	ETF	USD	244358bd-5c72-483d-9732-33630d465995	t
7eaddbb0-c41c-4408-a85d-d552cffbce90	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	NUSC	ETF	USD	5c21422a-6ff0-42b5-a534-7a2a79fd76f3	t
cd851ef5-0c2a-496f-bcb0-00507df0e8b3	d0e72bda-a80b-4248-8822-8282d3b87d08	NVD	ETF	USD	f697ece8-de17-44e9-a7d9-2a1f23272603	t
f5fe0ff3-ba74-4d45-a73c-0850797f96d8	d0e72bda-a80b-4248-8822-8282d3b87d08	OPPJ	ETF	USD	c1dd2f21-fde6-4ea8-8912-e8cc44cbe3d1	t
e46c5744-aa9f-4513-8264-e4241390928b	d0e72bda-a80b-4248-8822-8282d3b87d08	PABD	ETF	USD	40baee6c-5828-463c-a68a-b1b01b88d974	t
edda8bc5-eec4-4563-9942-691f344c4e93	d0e72bda-a80b-4248-8822-8282d3b87d08	PANG	ETF	USD	97b0f221-6ddc-4864-b96b-f832067aaad5	t
97c36704-feef-4027-8aa4-7d3bb91ef13f	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	PBJN	ETF	USD	7c2242e1-79cd-436a-bce8-be3cd3cbdf5c	t
929964f4-0f80-4cd4-9090-acb5adedafe6	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	PCS	ETF	USD	f3c3a5e0-275d-4c7a-8742-2ec0038506cd	t
ccc9a810-9dfd-4eed-afd1-70776e24b6c0	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	PCSG	ETF	USD	0bb0c22c-aada-4841-974b-133b5ba57378	t
a1c3fe08-af99-45c3-8388-f469cfda3704	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	PJAN	ETF	USD	51e47c0c-1e42-4722-8fe6-585f803d459d	t
5376be2b-7d01-44ce-840d-a86340e6317f	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	PMAP	ETF	USD	759c0d85-92e3-4b1d-b552-ecf4e751b92f	t
1c6e553d-1c2e-4540-9ab3-23b4491cc04a	258bd190-fdf8-4958-8fab-fe6ca772615b	PRXRF	ETF	USD	8b7da7b4-3d82-4e5d-9559-314729e9e0a9	t
5bc516a4-54ca-4b02-927c-94c78c007491	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	PSIL	ETF	USD	f5da467a-f94a-4fbb-8d26-60a604463ee8	t
49b3d672-d2cd-49f5-a6f6-62016af98067	d0e72bda-a80b-4248-8822-8282d3b87d08	QFF	ETF	USD	fc77acf7-433a-4126-be7f-efc993a3a5dc	t
baf4ed1a-ee9d-4b72-900a-32b33c5b0991	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	QFLR	ETF	USD	505730da-6cd4-442e-bbcf-ceafb29c5792	t
15646462-2767-4d66-8918-a409be0fe698	d0e72bda-a80b-4248-8822-8282d3b87d08	QQDN	ETF	USD	6c4da19c-cf51-4cf2-91c3-1287d050f183	t
5a4332ac-840c-4990-9be8-94b6635584da	d0e72bda-a80b-4248-8822-8282d3b87d08	QQQ	ETF	USD	550e9181-047f-4de1-b96c-defd535c66cf	t
8d316db4-01ff-41cb-b0c5-b646aa56888a	d0e72bda-a80b-4248-8822-8282d3b87d08	QQQI	ETF	USD	d24f4168-fcef-426a-af7a-e0307ec9809c	t
01d08592-e41e-4c68-81f6-ec34eaafe56e	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	RAFE	ETF	USD	131bf3df-8c40-43d4-abf1-4b6347540d11	t
29f3b992-9272-422f-ada8-541098979c8d	d0e72bda-a80b-4248-8822-8282d3b87d08	REMG	ETF	USD	47ae2c60-c81d-4863-86ff-3078305d958a	t
461f030c-d9b9-46a0-9278-3c26839bd73c	258bd190-fdf8-4958-8fab-fe6ca772615b	RSEAS	ETF	USD	d8ad204a-6dd9-4316-a9f7-24e7c2a8eac7	t
dce77684-b069-427d-b866-a80391b6e22d	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	RSPF	ETF	USD	cbda16a8-bdce-4f41-a51c-9dcbd0b7c8ee	t
fc5d0f46-8b7a-4558-a9db-18c2a768eca9	dcf7f292-7e49-40a1-a0c1-ed5db7f63b9b	RTHCS	ETF	USD	8e7202b9-c4bf-42f5-ab03-0f65da644ad4	t
964ae9d0-bd78-4a1b-8ed1-7ff9ab1bef95	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SCHC	ETF	USD	d9be7529-818c-483c-ae9e-a1e5a56fe115	t
7254ebbd-306c-4ff9-9656-83e9db829059	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SCHD	ETF	USD	85ffd135-ad52-44fe-9841-d4d6a14619ea	t
c38cdf2c-64d1-4d0f-93f0-6fa59804faee	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SCHH	ETF	USD	5cfd820c-4ff1-421a-88e1-7e10d3049be1	t
61893f37-e7b0-48bd-9bef-ddff73a871bc	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	SCSB	ETF	USD	8794704e-2548-4ba2-b634-218deb552415	t
26d2bb01-b654-477e-98ec-1181dee6899c	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SDEM	ETF	USD	165134a0-911f-47fa-9b06-5f2db24325f8	t
0df54524-3d87-431c-8cbd-2059df6b6e29	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SGRW	ETF	USD	25b4686a-a030-4d24-a5a8-fe9fe020054e	t
668d6101-fe9f-4054-a547-337e487eb3e1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SLV	ETF	USD	55e0110f-9b6e-4eb3-ab7b-a0650130fe76	t
1df128ed-bb27-4539-be70-f550d40b29a1	d0e72bda-a80b-4248-8822-8282d3b87d08	SMH	ETF	USD	c3d6be30-d086-44f5-bc0c-20c6d803e364	t
b9cbb57f-6680-4fce-abc6-dfd7c2feff6a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SPXV	ETF	USD	130912be-c269-45b1-9076-d656c0af17b6	t
41c00c11-123c-4187-98e8-cac6cd7e9818	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SPY	ETF	USD	27bd9479-b690-43ee-a75f-798ea8f02ada	t
e6aa9769-57d0-4d91-a885-b63d5a20ae5b	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	SRHR	ETF	USD	1df8c20a-e87f-48a2-9042-53f69bc38e06	t
b10646f4-47ff-4b3b-bb26-875ca77bac5b	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	TFI	ETF	USD	562b7e55-b108-4d75-8dec-ee5ec52dfeb8	t
1a57e7c0-c650-4ead-acd6-702467c1b07a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	TIIV	ETF	USD	2730dc24-4575-4f1a-8837-af60c36228c9	t
df87019e-305e-459b-85e1-1ee636bf8227	d0e72bda-a80b-4248-8822-8282d3b87d08	TLT	ETF	USD	488051db-ae3c-4e8a-b8e7-e3fad14c91a8	t
2fd6d8e3-1840-4fb6-b6dd-31d6c7fa259d	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	TLTX	ETF	USD	b4061bff-b527-4ced-8078-01445bd32cc7	t
f974296d-a73f-45c3-97bd-4bf45c509dd2	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	TMFC	ETF	USD	25c420b4-1b14-483d-bcd1-3df902316bcc	t
4c354f79-95b0-41a4-b2b8-7ef98207d54a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	TYD	ETF	USD	3c5ec92a-d65d-4205-9061-a4cc5d6c7b52	t
65594c39-b2c3-4821-90a3-684101e0835f	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	USD	ETF	USD	ca97dcd4-92b2-4f0c-bf42-58c8d95f68b8	t
7640bb8a-201a-4956-a4ea-ff9abd7dedd2	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	USLV	ETF	USD	bba047dc-acc7-47ca-a75f-98fa7eeb0c4f	t
f6238abe-22f5-43fb-8741-6a3dba43c342	d0e72bda-a80b-4248-8822-8282d3b87d08	UTWO	ETF	USD	73ffe110-5cd5-423f-922d-407dfe85be5a	t
4b1e73b4-678d-438c-8857-1729786354aa	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VEMY	ETF	USD	7ad5812c-2d15-4088-a0af-4e04fe7aaa76	t
d716bb63-aea4-45e1-afba-1b82a16fadde	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VETZ	ETF	USD	9efd7809-11b5-4954-b146-bb06bdc9f37b	t
e8728512-ef3c-4687-b795-11f5426b58bb	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	VFMV	ETF	USD	902d38cd-f6f2-4915-95a5-049aa90a07b9	t
670eebe3-6710-46c9-a2ad-db37bc0fc7e5	258bd190-fdf8-4958-8fab-fe6ca772615b	VGFAF	ETF	USD	9c5c3bdc-bdd6-4732-9afe-be9d49ad1b30	t
5e6a8bea-f2bd-4a9f-a088-9446bcd2ae52	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VIDI	ETF	USD	2d4a71ee-f7df-40b2-b39b-f4800238771e	t
3063f08d-9418-4a56-b55c-f1787f910239	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	VIXY	ETF	USD	e2d79de7-c695-4d92-889d-6fea5e44aaa6	t
1066ba16-9264-4209-aaaa-eb1e0ad72e27	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	VMAX	ETF	USD	5fd8e122-96f0-4e3f-bcae-203e3696a63b	t
41ef971e-23f6-4a74-b5a4-06caf2202aa1	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VO	ETF	USD	c3b7741e-750c-4b5d-8876-a2097d54fe8e	t
363f043f-bfd8-4062-9944-107c63bf6f68	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VOO	ETF	USD	bb13f312-30ee-4fa9-a21e-b85b815031ec	t
624b63be-201c-4cce-be5e-9bd16d545af7	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	VTI	ETF	USD	71b5414f-76ef-4d73-9cfc-403d6bc2db1b	t
571fbffd-ecff-4b0a-b29d-17db4ce90984	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	XBOX	ETF	USD	184523d6-a0fd-4237-af23-5d8955ccdf3b	t
1e9b6d44-2a8a-465b-96bd-02cd699fd0cd	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	XCOM	ETF	USD	07d5c80c-426f-4b74-9dc3-9734ab67c2a5	t
c55204f9-30d3-4f15-940c-b5af5559b1d3	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XES	ETF	USD	ae6ab737-9b61-4ee6-95c5-081c831ac2c6	t
3a6e4b50-c51a-4f48-a4b9-8d0652ca2b6c	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLB	ETF	USD	97c3750f-d084-49c4-8260-3faa7cfc6f25	t
6e726bd4-b7c4-43bd-83d4-4cb2ca756ee6	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLC	ETF	USD	3f25efde-6658-41e6-948b-b4bbb35425a7	t
508d5272-40f0-4f05-a2d0-9f09879511b0	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLE	ETF	USD	c021f278-4e41-4874-bdd5-53daafdec02d	t
18962fee-0ba6-4622-aeb2-53da401ef716	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLF	ETF	USD	92612bb2-dc36-440c-a6b5-212bf95927fd	t
6dba1412-8eb8-441c-9630-93ac4a9a948a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLI	ETF	USD	a8bf53c8-a89d-4b0a-9b60-dae054d25c3e	t
2b52d3de-6ff0-4d81-838f-f77e48daa626	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLK	ETF	USD	e08d4559-f887-454a-91bb-bb4f9adb2286	t
53510fea-0a36-4842-9319-66c9577cb285	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLP	ETF	USD	5fd67814-aafd-4556-a340-1941e4f8f868	t
e04d916a-0f88-4e68-9eec-de780eb6922a	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLRE	ETF	USD	f1e1a6cd-3541-4496-bb38-2904f0abe901	t
229639db-5375-41cc-b0a5-ee476fe16825	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLU	ETF	USD	bcdcf501-e4b6-45ce-8814-7582ed0e4ac0	t
1a8a2a85-dc6d-4b7e-85c5-0b4e7cf5304b	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLV	ETF	USD	07f3b80a-a984-4827-95e1-c7e5924525a6	t
a28d0e09-2648-435d-b509-90208e703395	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XLY	ETF	USD	b921a09e-153c-461e-bebe-c6d574d6292b	t
30714ce5-fbd8-4168-87fc-09b84de483d7	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XMHQ	ETF	USD	60dbfee1-650e-41e8-b5e9-543f4423834d	t
b4e9b75a-f669-401b-a583-b848dfd31b2b	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XSW	ETF	USD	4f4e2906-80e7-4967-8dd7-b4d7aeb47cea	t
a1e29acc-c9fa-4d5a-919b-070c99364e28	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	XYLD	ETF	USD	681b7256-21d0-4d1d-870c-83b7f2e2d95d	t
4bd2a415-08df-4af6-a49b-fbdb2ef13c36	aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	ZECP	ETF	USD	3de25967-2704-463b-a8ba-61a5b0362747	t
ca1e281c-33fd-4c70-a6bc-d5ef54feffa4	e3092bbf-e45c-43f6-91d6-294e26f2dc6b	ZIG	ETF	USD	ecbb94c6-36c9-448c-8f94-a18bffa62343	t
0ee41169-969f-484c-a211-02d4c6203ebf	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ADANIPORTS.NS	EQUITY	INR	49b0f884-4fc0-487a-8df9-d8947744c0af	t
68fec375-1c9c-4c64-8d5c-aa7070a1409f	19045ae9-fb5b-40fe-b7c8-db8611729bd2	AMDIND.NS	EQUITY	INR	4e491149-e50e-4b16-986d-c46bd751b272	t
5aac3cde-ac74-4ab5-8fb4-81a84a8f120f	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ASIANPAINT.NS	EQUITY	INR	33b3c743-b542-475f-8419-b3953efb8fcd	t
3cc1a394-ac11-43c6-a5d5-31ba2ecc5018	4ba3d002-d2e9-47c1-8d71-bf963117babb	AXISBANK.BO	EQUITY	INR	e6dbb2e8-f403-445a-9f82-65af044eccc4	t
db4dd49c-1a1b-4e06-a9c6-2a927aa5a871	19045ae9-fb5b-40fe-b7c8-db8611729bd2	AXISBANK.NS	EQUITY	INR	e6dbb2e8-f403-445a-9f82-65af044eccc4	t
b97b48a3-8dd0-42db-a947-0c34ddb88b4e	4ba3d002-d2e9-47c1-8d71-bf963117babb	BAJFINANCE.BO	EQUITY	INR	14fbd4f5-fc17-47bb-b2c8-ab3a78af744b	t
8bb163ec-731e-43c3-8742-21ddfa285ad4	19045ae9-fb5b-40fe-b7c8-db8611729bd2	BAJFINANCE.NS	EQUITY	INR	14fbd4f5-fc17-47bb-b2c8-ab3a78af744b	t
19833ac4-7ccc-4278-bc14-a372f3d21ed7	19045ae9-fb5b-40fe-b7c8-db8611729bd2	BHARTIARTL.NS	EQUITY	INR	3e4f82f5-2db8-489f-a745-498593510094	t
74c99244-2571-4f7d-b387-1a82232d9b6d	19045ae9-fb5b-40fe-b7c8-db8611729bd2	DOLLAR.NS	EQUITY	INR	880e00c3-5890-4bae-b9a2-946f77dce07b	t
16459e45-3ebf-4d61-843c-dfef97a032ab	4ba3d002-d2e9-47c1-8d71-bf963117babb	ETERNAL.BO	EQUITY	INR	6936487b-4115-4a38-9009-ae594bf305f4	t
93c734bf-dbb2-4bd2-beed-075cc1d0c366	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ETERNAL.NS	EQUITY	INR	6936487b-4115-4a38-9009-ae594bf305f4	t
b2226a13-01c8-4149-9f4e-5356b5399279	19045ae9-fb5b-40fe-b7c8-db8611729bd2	GOODLUCK.NS	EQUITY	INR	bc404dc5-dbdb-430c-832a-a9f421e77e8d	t
2c5df309-1764-4ab6-bba6-a4ef3a041499	4ba3d002-d2e9-47c1-8d71-bf963117babb	HCLTECH.BO	EQUITY	INR	29757a28-2ffe-465a-a4eb-7bc43922520a	t
aa717589-4c33-45d5-a4f7-ca702053e27c	4ba3d002-d2e9-47c1-8d71-bf963117babb	HDFCBANK.BO	EQUITY	INR	3be1b773-7e19-40b5-9032-6b135ee645b3	t
3fa54668-13ee-4262-b4fd-da3f98d674ff	19045ae9-fb5b-40fe-b7c8-db8611729bd2	HDFCBANK.NS	EQUITY	INR	3be1b773-7e19-40b5-9032-6b135ee645b3	t
b89f3dc7-8014-4181-8bc8-0a078276e9b8	19045ae9-fb5b-40fe-b7c8-db8611729bd2	HINDUNILVR.NS	EQUITY	INR	006b236f-9603-4e19-adb2-6816bf4598dd	t
d3211148-79a5-4e35-a580-9806fb01f433	4ba3d002-d2e9-47c1-8d71-bf963117babb	ICICIBANK.BO	EQUITY	INR	4ce7b3fe-8a44-4992-8121-56366db7c7b8	t
8d64a909-aff6-4f92-b7a8-9375f96e0f50	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ICICIBANK.NS	EQUITY	INR	4ce7b3fe-8a44-4992-8121-56366db7c7b8	t
a0eabdb8-aa0a-4b12-9753-f7a0beec0325	4ba3d002-d2e9-47c1-8d71-bf963117babb	INFY.BO	EQUITY	INR	e4b6be77-2bb1-4a07-8e3e-6b4c49efd32f	t
8f2f9394-bfcb-44c2-baf9-0a04d9610fd1	19045ae9-fb5b-40fe-b7c8-db8611729bd2	INFY.NS	EQUITY	INR	e4b6be77-2bb1-4a07-8e3e-6b4c49efd32f	t
5a9e832d-03b7-4f3e-8e05-836822016b3f	19045ae9-fb5b-40fe-b7c8-db8611729bd2	INTLCONV.NS	EQUITY	INR	2c48cd91-24a1-4e8d-89d1-76696478aad5	t
095e581c-5306-420e-a0fd-9246cd5fcb69	4ba3d002-d2e9-47c1-8d71-bf963117babb	ITC.BO	EQUITY	INR	cf3fa89b-b2bd-4529-9666-74306fe78678	t
dd57fc1e-4120-4d44-87a8-39fd8ef0a611	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ITC.NS	EQUITY	INR	cf3fa89b-b2bd-4529-9666-74306fe78678	t
ffa2e70d-556d-4b6b-b65e-b166d0e2e135	4ba3d002-d2e9-47c1-8d71-bf963117babb	KOTAKBANK.BO	EQUITY	INR	439a0d5c-adc6-492a-b4b6-4a2c21e74443	t
371cef69-77cc-48a5-a10a-6bebc75091ed	19045ae9-fb5b-40fe-b7c8-db8611729bd2	KOTAKBANK.NS	EQUITY	INR	439a0d5c-adc6-492a-b4b6-4a2c21e74443	t
fb4f4179-c961-4958-b45f-eefd1ac2d4e2	19045ae9-fb5b-40fe-b7c8-db8611729bd2	LICI.NS	EQUITY	INR	4666386d-9132-497a-a997-4143bd64542e	t
aa912a40-e7f7-4c85-8052-99635cb72472	4ba3d002-d2e9-47c1-8d71-bf963117babb	LT.BO	EQUITY	INR	1a46031c-a34a-4866-9bd2-d0d83b3f2a7c	t
c599ad29-ce0a-4e22-8114-b52d8dc5d9e1	19045ae9-fb5b-40fe-b7c8-db8611729bd2	LT.NS	EQUITY	INR	1a46031c-a34a-4866-9bd2-d0d83b3f2a7c	t
a6fc1262-742b-41a1-9503-7cb6a4920ad3	4ba3d002-d2e9-47c1-8d71-bf963117babb	MARUTI.BO	EQUITY	INR	7b860aa6-a96a-40f5-b925-dfdf92dc1ef4	t
dcad0978-32de-4930-ad9e-47366953d464	19045ae9-fb5b-40fe-b7c8-db8611729bd2	MARUTI.NS	EQUITY	INR	7b860aa6-a96a-40f5-b925-dfdf92dc1ef4	t
8fd81d51-3870-4afd-abde-fd28d8b2acb9	4ba3d002-d2e9-47c1-8d71-bf963117babb	META.BO	EQUITY	INR	31bf37cb-96f9-4d43-9d41-07c308d31e2e	t
4cbde829-fd72-441c-8c96-1e7b858b4272	19045ae9-fb5b-40fe-b7c8-db8611729bd2	NTPC.NS	EQUITY	INR	200d4672-2f2a-4b1d-84e8-79e052dd7f1b	t
babe9231-f8e2-47fa-a2af-016749d76b8a	4ba3d002-d2e9-47c1-8d71-bf963117babb	RELIANCE.BO	EQUITY	INR	ee729a8a-b282-4712-85ef-381bc85d7313	t
3f0bffcb-2648-4965-8165-8af37fdeb79b	19045ae9-fb5b-40fe-b7c8-db8611729bd2	RELIANCE.NS	EQUITY	INR	ee729a8a-b282-4712-85ef-381bc85d7313	t
49c8881a-40d4-4d00-90d5-43c75269ed08	4ba3d002-d2e9-47c1-8d71-bf963117babb	SBIN.BO	EQUITY	INR	10fe3cba-30c4-46fa-9315-a32e5321060f	t
1c9d4f84-fc67-403a-91d3-3f0b26da2b1b	19045ae9-fb5b-40fe-b7c8-db8611729bd2	SBIN.NS	EQUITY	INR	10fe3cba-30c4-46fa-9315-a32e5321060f	t
c7eeeef6-de8b-4f2e-b684-688f4e1ab4d7	19045ae9-fb5b-40fe-b7c8-db8611729bd2	SUNPHARMA.NS	EQUITY	INR	4fd7cd86-0f5e-4c97-bd14-17469fe03000	t
06ca094d-5737-4a78-8120-3fff5f448064	4ba3d002-d2e9-47c1-8d71-bf963117babb	TATASTEEL.BO	EQUITY	INR	be62b5ab-8955-465b-8117-96dde4c70701	t
0ca44d5a-ee3a-47c5-809e-17368faa2dd7	4ba3d002-d2e9-47c1-8d71-bf963117babb	TCS.BO	EQUITY	INR	50f53796-13f8-4330-ae0f-9452bed0252d	t
18b1ede2-48cb-4efe-86ad-7c2bcfdefaea	19045ae9-fb5b-40fe-b7c8-db8611729bd2	TCS.NS	EQUITY	INR	50f53796-13f8-4330-ae0f-9452bed0252d	t
06570579-8149-4488-b5f0-d824b301586e	19045ae9-fb5b-40fe-b7c8-db8611729bd2	TITAN.NS	EQUITY	INR	a9f5fa9a-a842-4f0f-b547-ff70bca7607b	t
f9397ef2-e653-4396-9ca8-636f66b68fff	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ULTRACEMCO.NS	EQUITY	INR	5b71847e-623f-4634-83ac-81e9b9fc879e	t
92977229-f1ec-4c93-94a7-da0c11f62b41	19045ae9-fb5b-40fe-b7c8-db8611729bd2	WIPRO.NS	EQUITY	INR	5a89f9e1-6ebf-4210-bfb2-1fef1b200820	t
98abcf61-feb0-4b9a-85fa-60cf8b439e6e	7f550406-f016-435f-85ae-a6f0244d046c	FX:AUDUSD	FX	USD	2dd9ef26-b721-4216-a23b-5eb8e97bfcae	t
3a02fac9-371f-4e4e-afd7-39ad97f22fc3	7f550406-f016-435f-85ae-a6f0244d046c	FX:CADUSD	FX	USD	d25bcf7d-9eaa-4fab-8c2b-54f11f4f6fe5	t
320a2340-19c3-442b-9e5a-dc9ebde3cfd4	7f550406-f016-435f-85ae-a6f0244d046c	FX:CHFUSD	FX	USD	d7ae7ba9-ab72-4c8d-824b-7f4a818099ec	t
a46bbf9f-32eb-4497-b1d9-26dac6a158b2	7f550406-f016-435f-85ae-a6f0244d046c	FX:EURGBP	FX	GBP	855b2cbe-7b99-45cb-83a9-50872dbe2832	t
aced835f-6977-460a-9a3a-57a93bd1fe10	7f550406-f016-435f-85ae-a6f0244d046c	FX:EURINR	FX	INR	d10f8b8a-8677-420e-a6fb-f763d3453d3c	t
b7190806-2709-462d-9831-b2cffcce9eee	7f550406-f016-435f-85ae-a6f0244d046c	FX:EURUSD	FX	USD	4079bae8-de14-48df-a20f-ed8773d2fe7f	t
c1eb3bdb-6e26-4dcf-9ec6-3db8ce2486ff	7f550406-f016-435f-85ae-a6f0244d046c	FX:GBPINR	FX	INR	bef4dd7f-d3a8-4171-9163-0c56d353fe1d	t
2968e598-e42e-40dd-b191-18a1208fc5e0	7f550406-f016-435f-85ae-a6f0244d046c	FX:GBPUSD	FX	USD	93454c8d-a40a-462d-8fcb-dbc063c587f4	t
6433b67c-26e2-4008-b3fa-9198fb01bd68	7f550406-f016-435f-85ae-a6f0244d046c	FX:INRUSD	FX	USD	abeeeacb-a6bb-495a-b591-970bc309ef93	t
c22ab02b-dd89-47e1-8967-d4cc2b8f1604	7f550406-f016-435f-85ae-a6f0244d046c	FX:JPYUSD	FX	USD	1f5f4861-022b-40dc-936d-ffa1b362e1ef	t
b4491d45-3309-40ad-9f52-a7dd15a07fd6	7f550406-f016-435f-85ae-a6f0244d046c	FX:NZDUSD	FX	USD	931aac9f-40c4-4dd1-8fc8-57bad5851a5f	t
52a087fd-510d-42b5-a4f6-d60b0587abb2	7f550406-f016-435f-85ae-a6f0244d046c	FX:USDGBP	FX	GBP	1886a17a-94d7-4e88-be59-f624f408e489	t
3fb68dc8-938c-4145-961d-45650ac9286f	7f550406-f016-435f-85ae-a6f0244d046c	FX:USDINR	FX	INR	bdae9188-bcd9-4017-86b5-f0e6656a1943	t
7d776caf-40ce-44dd-b908-d2aa69d5a139	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:ADA-USD	CRYPTO	USD	8aae40c5-f549-4243-9b3b-24cdee4838e4	t
6704d60b-f6dc-43f8-876a-483270d14b68	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:AVAX-USD	CRYPTO	USD	4304d601-6925-4e1a-a5a4-d3708e825d82	t
1ee420b8-498d-4a5d-bbbd-0115f60a51c4	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:BCH-USD	CRYPTO	USD	a4cdab7a-7470-45f5-9406-60ddb1947459	t
8dd0b8f5-6b71-46cb-9231-e731be0d69a9	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:BNB-USD	CRYPTO	USD	cf1ef1ac-f873-4389-9b56-79d47f4c396e	t
0aef6acb-8fb6-4735-9b22-46c1aa982206	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:BTC-INR	CRYPTO	INR	d59f4602-3d4c-4056-bd10-36babaff194e	t
6c33833f-c001-41d7-ad23-3a20e41d85a3	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:BTC-USD	CRYPTO	USD	ba26c221-4449-4fc8-bc11-893b51d67f95	t
4d344b18-1395-473b-b790-6d29e5fe71af	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:DOGE-USD	CRYPTO	USD	00ef491f-b66c-4f9d-9d7f-3dc619c688e4	t
4964b5b3-d4f3-4359-a2de-d0624bef271d	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:DOT-USD	CRYPTO	USD	452d9461-57fe-4bdf-a5ed-075b84ad141f	t
056c4aaa-e529-4b13-b2ff-695ff0f6295e	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:ETH-USD	CRYPTO	USD	1397a09c-6717-41ae-a618-756bd02edb95	t
3d4b5df2-3ac3-465f-9f65-eb1487d6437a	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:LINK-USD	CRYPTO	USD	32581f98-9339-40e2-90e0-2eafa660755c	t
ef0aa7e0-c17b-48f9-aa2d-134b6965ef7a	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:LTC-USD	CRYPTO	USD	dae215d9-bdc2-40e2-a73c-b3809ce850b1	t
69735236-b969-44a4-8a0b-d05894a48d55	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:SHIB-USD	CRYPTO	USD	4cf84d28-c96d-49f7-9aca-d93a5f531644	t
1d7302fd-84fa-4e45-bb9f-770f74f633cb	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:SOL-USD	CRYPTO	USD	77d17ff9-18c2-4bf8-9e98-7f72544a54d7	t
2be8f122-7db8-4083-a0fa-085d879ab88b	a21cedd8-7dfb-4092-96d5-0eb72e19a08e	X:XRP-USD	CRYPTO	USD	9d2e6a20-e004-48ee-a1b5-38c47e163e81	t
0dbbdd7c-752a-40c7-b181-1657b50a71e9	4ba3d002-d2e9-47c1-8d71-bf963117babb	BAJFINANCE	EQUITY	INR	161720e6-fd34-4a18-812e-98bf3181ee0d	f
2e85e27b-0826-4f94-9e36-d3d5acaa4ac4	4ba3d002-d2e9-47c1-8d71-bf963117babb	MARUTI	EQUITY	INR	45d2a99e-8d28-458c-9baf-0c6f2f62a9bf	f
1829e69e-7a97-459d-bcba-b369d28f95b2	4ba3d002-d2e9-47c1-8d71-bf963117babb	SBIN	EQUITY	INR	10fe3cba-30c4-46fa-9315-a32e5321060f	f
28c6cc0a-597e-48cc-ae96-a1af0b2b15c9	4ba3d002-d2e9-47c1-8d71-bf963117babb	TITAN	EQUITY	INR	459b8ae7-bd46-4965-9828-5bf8c78d83f0	f
701cf188-a17c-409a-8455-83369ddd9842	19045ae9-fb5b-40fe-b7c8-db8611729bd2	TATASTEEL	EQUITY	INR	a0c7cacf-16fd-4f8d-9c34-1f815ad4f4a1	f
80da37d3-a63d-4046-b5ef-3237d8d3a279	4ba3d002-d2e9-47c1-8d71-bf963117babb	AXISBANK	EQUITY	INR	4aa3dfc6-b29a-4fcd-ba4d-dc4fcdb1d1bd	f
149e9f0f-c380-447c-8508-b21df74d6aaa	19045ae9-fb5b-40fe-b7c8-db8611729bd2	LT	EQUITY	INR	adc31998-1822-4ea8-a4af-67009d5609a9	f
8e269d1a-856b-48f5-a22a-079c31e427ec	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ITC	EQUITY	INR	0c81d2e2-6e6f-4c02-aa99-150da4797efb	f
6b8594cb-015a-4e9d-9832-8e81c09a27ea	4ba3d002-d2e9-47c1-8d71-bf963117babb	HDFCBANK	EQUITY	INR	e7a230ce-9831-413b-9892-6714560bfb17	f
4f74e4a5-74c3-40f1-af3f-770f97f0f39d	4ba3d002-d2e9-47c1-8d71-bf963117babb	RELIANCE	EQUITY	INR	51aa71da-7638-4662-8c9a-133856ad91a5	f
0b87ddb6-71c5-42ed-93ea-c32f4ec37b6e	4ba3d002-d2e9-47c1-8d71-bf963117babb	ICICIBANK	EQUITY	INR	f0b8f33f-f1b8-479a-bad6-ed74e0adb8ae	f
243ae40c-f4b4-434a-bcbe-ba4f64e88054	19045ae9-fb5b-40fe-b7c8-db8611729bd2	HCLTECH	EQUITY	INR	aac0a9a0-a2a2-401c-b331-679c3df483d2	f
80287799-a11e-4446-bc5d-e0b4a723227c	19045ae9-fb5b-40fe-b7c8-db8611729bd2	HINDUNILVR	EQUITY	INR	d28731a1-aa94-479b-a9aa-a57b75c273d1	f
8cb9fd4a-69de-454f-ab7f-c8b810658e56	4ba3d002-d2e9-47c1-8d71-bf963117babb	KOTAKBANK	EQUITY	INR	096a7449-dfaf-4fc7-8e71-8a85da76a1cd	f
1263979d-4f02-4b20-9e08-b6f1398f9e76	19045ae9-fb5b-40fe-b7c8-db8611729bd2	TCS	EQUITY	INR	49e0075e-8a25-44c8-8725-37c3487e7782	f
33507f9d-e601-428a-a60a-e1fdbcdb1320	4ba3d002-d2e9-47c1-8d71-bf963117babb	SUNPHARMA	EQUITY	INR	6553426d-68dc-4ead-a4ea-a005b45b6980	f
2ffac8c0-a4db-44d0-92e4-e705e93257d1	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AMZN	EQUITY	USD	038a8b0d-457a-4f08-a81f-d42d8c325a38	f
2e7eb9cd-ac18-47a0-92d7-c6548dd53a2a	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MSFT	EQUITY	USD	886021eb-070a-49df-8cb2-6efb891f009a	f
4b661982-0804-4f99-a0c5-8484c1664f22	84f9b6b1-36cb-4e0a-8870-b626938caf9a	NVDA	EQUITY	USD	c872055c-97d0-4fce-bd8b-ecc0db6d7c2e	f
1b5d23ce-55bb-4e1d-8741-f72294cae55b	84f9b6b1-36cb-4e0a-8870-b626938caf9a	GOOGL	EQUITY	USD	a37e41d0-5396-43cc-bd61-f380a7f53417	f
4c088ae2-a1b7-4464-8ec9-8adc3f61e3f5	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AMD	EQUITY	USD	09e8dff0-338a-4c2e-b30d-ea8505a8e379	f
8b82eb2d-9a91-4203-ba18-9635f951f1f8	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ABNB	EQUITY	USD	e58cfbd9-588c-46b9-ad7b-d39d23ee1624	f
05366a68-4b7e-466b-8d15-4b0e57b2c273	84f9b6b1-36cb-4e0a-8870-b626938caf9a	INTU	EQUITY	USD	408e5c1e-2328-4b90-87ce-c9d14bbac616	f
2b667a44-35f4-4cfc-b963-b6257873f9d1	84f9b6b1-36cb-4e0a-8870-b626938caf9a	COIN	EQUITY	USD	aad40412-d934-4ff9-8ed9-70cce7030717	f
10fba904-bfd2-490d-a7e3-dd4824daa9b6	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MAR	EQUITY	USD	ac9881b0-b656-4e17-bd9c-302c81635387	f
84fcd4a7-ecb2-4fe0-a81d-0269267a4a80	84f9b6b1-36cb-4e0a-8870-b626938caf9a	PYPL	EQUITY	USD	fcaf97c0-9777-4d64-a816-36efee255468	f
097b2282-5ae3-4504-b23e-87120e0c05eb	84f9b6b1-36cb-4e0a-8870-b626938caf9a	CRWD	EQUITY	USD	c6f39ded-d5db-47a6-b1b5-f52cd83619d3	f
750f13c0-dac2-4241-8ba8-4313f0aafe7b	78229f55-a5e7-4d56-80ad-b42a2d22304d	WMT	EQUITY	USD	741e200e-1c68-4b8d-9d37-15928b0f200d	f
5c263d28-5757-485a-9d0f-42cfe6cbe5f4	84f9b6b1-36cb-4e0a-8870-b626938caf9a	DDOG	EQUITY	USD	ca226169-a754-480d-99b6-7db0eb725f4f	f
062eb28a-33c6-4a0a-8ceb-c25a1f2ec5b7	84f9b6b1-36cb-4e0a-8870-b626938caf9a	KLAC	EQUITY	USD	054dc0b0-71f0-4a30-acd0-9776112b792c	f
11341d05-68ef-4509-b99a-98989b3be911	84f9b6b1-36cb-4e0a-8870-b626938caf9a	CDNS	EQUITY	USD	481e29be-7e6e-4f03-afed-f11df09e4e0d	f
ca8a728a-fcc9-4d6b-92d4-d4b51f48e564	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ZM	EQUITY	USD	223cc0d5-4976-485b-9d0b-22b50a374757	f
5af872d9-b2d2-42f3-8a0b-e4829fd2cf34	78229f55-a5e7-4d56-80ad-b42a2d22304d	SHOP	EQUITY	USD	4cec1505-9985-40e3-bc55-4b73e9cd3a08	f
2ee7c356-c50a-4add-89ab-00e40f162ff3	84f9b6b1-36cb-4e0a-8870-b626938caf9a	PLTR	EQUITY	USD	4c245422-1d0b-4db9-8c2a-0c8c2c2232e6	f
6d191028-c1e8-47f9-afcd-281b754e7d4c	84f9b6b1-36cb-4e0a-8870-b626938caf9a	TXN	EQUITY	USD	b7cda866-b3a5-4bc5-8d72-020261e56f55	f
6899e7de-06ac-4240-9654-21008c1df763	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MDLZ	EQUITY	USD	f94aec7b-0102-47db-9f8f-a88fb1659056	f
2b999fa9-444d-4225-8ecb-748b11bfb93b	84f9b6b1-36cb-4e0a-8870-b626938caf9a	SBUX	EQUITY	USD	e0da9cee-9cee-419f-b560-d6f247d14216	f
3599e7b5-6db8-4701-aec4-e9a8c172081b	84f9b6b1-36cb-4e0a-8870-b626938caf9a	LULU	EQUITY	USD	47a994be-b9e0-4e44-82cb-e1100a872804	f
b1ad73bb-d63c-49b4-a2b9-df8df7d840c0	84f9b6b1-36cb-4e0a-8870-b626938caf9a	LRCX	EQUITY	USD	7d53183c-8ea7-4202-89b7-4119fb9842b1	f
5a7a48f8-b42b-488e-a6cd-22db2a04d5b4	84f9b6b1-36cb-4e0a-8870-b626938caf9a	PANW	EQUITY	USD	9d2e35e3-e7fb-40e7-ad6c-e6e58062444b	f
986f0702-ee6a-4357-be5e-d34671a1f937	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AMGN	EQUITY	USD	e90d2462-6ab6-4f7c-81d1-b2aaf407971c	f
3be9df29-37de-42e4-bd3a-498734df9104	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AVGO	EQUITY	USD	db01874c-39c3-45f2-b3ae-3d040597ce8e	f
617ff79b-e495-4652-9730-a307e4ffd6e0	84f9b6b1-36cb-4e0a-8870-b626938caf9a	GILD	EQUITY	USD	e9e009c6-618c-4a26-8554-aa381b535967	f
40ee5772-e9ff-4c4d-8678-11cc3b08a19f	84f9b6b1-36cb-4e0a-8870-b626938caf9a	CMCSA	EQUITY	USD	cd1a0267-2a9d-440e-8a14-94307140270b	f
125d3284-cfb3-4414-8e72-cb62b0acce01	84f9b6b1-36cb-4e0a-8870-b626938caf9a	INTC	EQUITY	USD	cfad308e-9aa2-490f-8a61-2d0cd32ec048	f
3107da94-bc88-4e14-9ef8-b0d7c65b36fb	84f9b6b1-36cb-4e0a-8870-b626938caf9a	KDP	EQUITY	USD	9176df4b-b543-436d-a290-2611e668cbb4	t
3b0fdc13-5bf1-4009-b178-046d8c05a9ce	84f9b6b1-36cb-4e0a-8870-b626938caf9a	CSX	EQUITY	USD	0bebfc16-63a7-4b6d-bea7-aaf136b20076	t
1eb8c547-8f98-4018-b78e-833bd58de470	84f9b6b1-36cb-4e0a-8870-b626938caf9a	TEAM	EQUITY	USD	afb8e8be-624e-47d6-9975-5e0047eb4943	t
0d08f2b7-5e07-4d94-a16e-d1e6f899b99d	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ROKU	EQUITY	USD	817f7224-7664-4905-b96c-2d365e0851da	t
7f6f7bf5-3869-4ae7-9721-6734a721ecab	84f9b6b1-36cb-4e0a-8870-b626938caf9a	EA	EQUITY	USD	3ba27e3e-f901-4ce6-9348-444ebce9982d	t
8955861e-ecf4-4fdd-9b23-f35dc9c18022	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ORLY	EQUITY	USD	f4c9b098-826c-49b9-9de5-5d1aa71e43f5	t
4ef05565-abf5-49d0-8e51-9bfdc7fb58d5	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MELI	EQUITY	USD	acf9d5b2-b1ee-4802-b1d4-a2287bc026be	t
98f21fe6-b6da-467f-a439-e9510485e439	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MRVL	EQUITY	USD	436c1d56-26e6-4b24-8302-617a5f067c2c	t
8469e09c-3042-482e-a5a4-14db5863ceb4	84f9b6b1-36cb-4e0a-8870-b626938caf9a	SNPS	EQUITY	USD	56f98cf9-c905-47e4-a7d9-e3d8042b5e92	t
ce96433b-eee6-473c-b9e7-c2d9c6fdcb91	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ADP	EQUITY	USD	2c38937b-7ee0-4c58-bdf4-99204fea6e21	t
cb5949df-8acf-44ef-a013-503403fd52b1	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ISRG	EQUITY	USD	a005ed2c-3488-4943-ab92-0fe1d1fbdf7a	t
f55219d6-174f-4e6a-ae03-9389abf0c709	84f9b6b1-36cb-4e0a-8870-b626938caf9a	BKNG	EQUITY	USD	047c9096-beb9-4aa9-b3a9-353cdfdcb17a	t
437928af-14f8-48e8-99bc-e622c0d1ba07	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ADI	EQUITY	USD	a124eb62-67c9-4bd8-9562-02685e4af48b	t
b9368fe2-2e1f-48ae-ba21-58f0e4326687	84f9b6b1-36cb-4e0a-8870-b626938caf9a	MU	EQUITY	USD	9d54ebad-1cef-48da-be12-728f380ac87c	t
5d92545e-dd1c-42c4-8509-fa1a2eb51e65	84f9b6b1-36cb-4e0a-8870-b626938caf9a	AMAT	EQUITY	USD	d2fc84c7-3996-4e5b-98cc-759a304c8751	t
66fa667f-b214-46b5-9e18-f47bab83fd1e	84f9b6b1-36cb-4e0a-8870-b626938caf9a	QCOM	EQUITY	USD	866bf48c-4061-4e5c-8737-56111e2ed8a1	t
9c7bb0fa-eeb1-441e-a7f9-9bac1b62724f	84f9b6b1-36cb-4e0a-8870-b626938caf9a	PEP	EQUITY	USD	fea50f76-2be6-4656-a950-a7d1fb6069c5	t
7b466d64-1662-4018-9d28-87adaf14808b	84f9b6b1-36cb-4e0a-8870-b626938caf9a	CSCO	EQUITY	USD	c84ce63b-e0e8-4cf8-974e-7fdf9d64cee2	t
6d32ce03-5ec2-4f54-a668-1187ff528622	84f9b6b1-36cb-4e0a-8870-b626938caf9a	ADBE	EQUITY	USD	382aca84-69e7-4d1c-8166-4e9db9743c69	t
e6c90baf-2bcb-4e19-87ab-88221f7e4735	84f9b6b1-36cb-4e0a-8870-b626938caf9a	COST	EQUITY	USD	897ec129-7e79-4e96-9ec2-c70ecc631c14	t
9ac406b2-9220-4dd5-954e-67be93c13191	84f9b6b1-36cb-4e0a-8870-b626938caf9a	NFLX	EQUITY	USD	52d66bf1-e2df-4c60-b8fd-5864991fce4d	t
a9261fab-37f2-493a-9327-40e8bbeb99a0	78229f55-a5e7-4d56-80ad-b42a2d22304d	HON	EQUITY	USD	74e28473-e28b-4a5c-a89b-c7663b203cc4	t
dc831439-42dc-4202-8cc3-c287b0338f1c	19045ae9-fb5b-40fe-b7c8-db8611729bd2	RELIANCE	EQUITY	INR	51aa71da-7638-4662-8c9a-133856ad91a5	t
e40a7b95-3aa0-40f6-89f1-be54ce8572c4	19045ae9-fb5b-40fe-b7c8-db8611729bd2	MARUTI	EQUITY	INR	45d2a99e-8d28-458c-9baf-0c6f2f62a9bf	t
83be8302-20b3-4335-8683-51cc9522facf	19045ae9-fb5b-40fe-b7c8-db8611729bd2	TITAN	EQUITY	INR	459b8ae7-bd46-4965-9828-5bf8c78d83f0	t
d910bb6e-d714-45a5-95b7-2a2c9e3f691b	19045ae9-fb5b-40fe-b7c8-db8611729bd2	SUNPHARMA	EQUITY	INR	6553426d-68dc-4ead-a4ea-a005b45b6980	t
15371cde-679b-4409-86c3-265ab9d961ed	19045ae9-fb5b-40fe-b7c8-db8611729bd2	BAJFINANCE	EQUITY	INR	161720e6-fd34-4a18-812e-98bf3181ee0d	t
e0a9201f-d716-42c8-a1fa-5477c2adbbf6	19045ae9-fb5b-40fe-b7c8-db8611729bd2	KOTAKBANK	EQUITY	INR	096a7449-dfaf-4fc7-8e71-8a85da76a1cd	t
33600c99-f553-4d0d-96f3-8a6a0ff04ee3	19045ae9-fb5b-40fe-b7c8-db8611729bd2	AXISBANK	EQUITY	INR	4aa3dfc6-b29a-4fcd-ba4d-dc4fcdb1d1bd	t
2737715d-c2b5-4b6c-b15f-c0c333b5d11c	19045ae9-fb5b-40fe-b7c8-db8611729bd2	SBIN	EQUITY	INR	10fe3cba-30c4-46fa-9315-a32e5321060f	t
40b469ee-3d19-4ec0-a4f8-86cd80d07db0	19045ae9-fb5b-40fe-b7c8-db8611729bd2	ICICIBANK	EQUITY	INR	f0b8f33f-f1b8-479a-bad6-ed74e0adb8ae	t
be32902e-7e38-46f5-806a-5e6b8e9118ee	19045ae9-fb5b-40fe-b7c8-db8611729bd2	INFY	EQUITY	INR	1c6e0c28-5e69-46e3-ba5b-a0f0cdeb4735	t
dbd055ff-7cdc-482e-81bd-ad44fc099b67	19045ae9-fb5b-40fe-b7c8-db8611729bd2	HDFCBANK	EQUITY	INR	e7a230ce-9831-413b-9892-6714560bfb17	t
084a2ded-612f-4b16-a660-7c4defa82c08	4ba3d002-d2e9-47c1-8d71-bf963117babb	LT	EQUITY	INR	adc31998-1822-4ea8-a4af-67009d5609a9	t
1b43ca24-4f3c-4aa9-b1a1-26def849bce5	4ba3d002-d2e9-47c1-8d71-bf963117babb	TATASTEEL	EQUITY	INR	a0c7cacf-16fd-4f8d-9c34-1f815ad4f4a1	t
53bf2605-197e-4102-a09e-be3b7f48bbd0	4ba3d002-d2e9-47c1-8d71-bf963117babb	HCLTECH	EQUITY	INR	aac0a9a0-a2a2-401c-b331-679c3df483d2	t
9d81306b-95af-47dc-846c-1e0e980e2af1	4ba3d002-d2e9-47c1-8d71-bf963117babb	HINDUNILVR	EQUITY	INR	d28731a1-aa94-479b-a9aa-a57b75c273d1	t
780a8bb8-2bb9-47ea-a36b-244e963aadf9	4ba3d002-d2e9-47c1-8d71-bf963117babb	ITC	EQUITY	INR	0c81d2e2-6e6f-4c02-aa99-150da4797efb	t
75b345c0-2ff1-48e6-9ab8-a7d50677cbde	4ba3d002-d2e9-47c1-8d71-bf963117babb	INFY	EQUITY	INR	1c6e0c28-5e69-46e3-ba5b-a0f0cdeb4735	t
6105a72a-87da-444e-b7d5-358e3007c593	4ba3d002-d2e9-47c1-8d71-bf963117babb	TCS	EQUITY	INR	49e0075e-8a25-44c8-8725-37c3487e7782	t
bbed8c83-c8e2-4ee9-ba8d-7a39ad6a533a	3a8db2d8-9338-46c4-8843-0d67fff0e740	VOD	EQUITY	GBP	a30790ef-5585-4224-b5fc-cb4cb96b5166	t
60d4398d-b21c-4e29-9490-158ff2515d43	3a8db2d8-9338-46c4-8843-0d67fff0e740	AZN	EQUITY	GBP	b7f74122-4a07-4e10-904e-d2505750a0ad	t
\.


--
-- Data for Name: login_attempts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.login_attempts (attempt_key, failures, lock_level, locked_until, last_seen) FROM stdin;
730438182a139f7f2bd37ea660f5d3ac5015726af5c3f50434d5e626805928cc	5	0	0	1797472067234
5f7521f5497d4e8463ae03ffe86518cbf17a0ba8bd3022b591c1165af2ea1905	4	0	0	1797472799786
\.


--
-- Data for Name: market_prices; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.market_prices (instrument_id, price_date, close_price) FROM stdin;
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-11 00:00:00+00	344.80
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-12 00:00:00+00	348.18
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-13 00:00:00+00	348.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-14 00:00:00+00	346.38
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-17 00:00:00+00	346.11
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-18 00:00:00+00	350.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-19 00:00:00+00	352.97
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-20 00:00:00+00	352.75
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-21 00:00:00+00	349.92
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-24 00:00:00+00	348.03
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-25 00:00:00+00	351.54
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-26 00:00:00+00	353.77
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-27 00:00:00+00	352.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-11-28 00:00:00+00	349.54
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-01 00:00:00+00	346.37
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-02 00:00:00+00	349.51
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-03 00:00:00+00	351.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-04 00:00:00+00	350.16
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-05 00:00:00+00	346.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-08 00:00:00+00	342.88
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-09 00:00:00+00	345.99
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-10 00:00:00+00	347.80
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-11 00:00:00+00	346.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-12 00:00:00+00	342.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-15 00:00:00+00	340.05
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-16 00:00:00+00	343.49
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-17 00:00:00+00	345.62
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-18 00:00:00+00	344.72
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-19 00:00:00+00	341.41
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-22 00:00:00+00	340.18
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-23 00:00:00+00	344.20
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-24 00:00:00+00	346.87
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-25 00:00:00+00	346.49
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-26 00:00:00+00	343.72
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-29 00:00:00+00	344.41
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-30 00:00:00+00	349.05
6e7c837d-33f4-4c93-a4df-f956f537b551	2025-12-31 00:00:00+00	352.26
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-01 00:00:00+00	352.37
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-02 00:00:00+00	350.08
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-05 00:00:00+00	352.30
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-06 00:00:00+00	357.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-07 00:00:00+00	360.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-08 00:00:00+00	361.23
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-09 00:00:00+00	359.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-12 00:00:00+00	361.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-13 00:00:00+00	367.08
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-14 00:00:00+00	370.56
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-15 00:00:00+00	370.76
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-16 00:00:00+00	368.50
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-19 00:00:00+00	370.73
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-20 00:00:00+00	375.55
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-21 00:00:00+00	378.62
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-22 00:00:00+00	378.32
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-23 00:00:00+00	375.55
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-26 00:00:00+00	376.33
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-27 00:00:00+00	380.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-28 00:00:00+00	383.01
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-29 00:00:00+00	382.03
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-01-30 00:00:00+00	378.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-02 00:00:00+00	377.63
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-03 00:00:00+00	381.30
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-04 00:00:00+00	383.10
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-05 00:00:00+00	381.49
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-06 00:00:00+00	377.45
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-09 00:00:00+00	375.22
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-10 00:00:00+00	378.52
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-11 00:00:00+00	379.94
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-12 00:00:00+00	377.96
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-13 00:00:00+00	373.63
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-16 00:00:00+00	371.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-17 00:00:00+00	374.46
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-18 00:00:00+00	375.87
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-19 00:00:00+00	373.92
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-20 00:00:00+00	369.70
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-23 00:00:00+00	368.16
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-24 00:00:00+00	371.85
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-25 00:00:00+00	373.64
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-26 00:00:00+00	372.08
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-02-27 00:00:00+00	368.31
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-02 00:00:00+00	368.60
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-03 00:00:00+00	372.94
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-04 00:00:00+00	375.31
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-05 00:00:00+00	374.31
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-06 00:00:00+00	371.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-09 00:00:00+00	373.53
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-10 00:00:00+00	378.50
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-11 00:00:00+00	381.43
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-12 00:00:00+00	380.93
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-13 00:00:00+00	378.27
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-16 00:00:00+00	382.21
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-17 00:00:00+00	387.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-18 00:00:00+00	390.79
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-19 00:00:00+00	390.51
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-20 00:00:00+00	388.02
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-23 00:00:00+00	392.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-24 00:00:00+00	397.82
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-25 00:00:00+00	400.91
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-26 00:00:00+00	400.42
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-27 00:00:00+00	397.70
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-30 00:00:00+00	401.38
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-03-31 00:00:00+00	406.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-01 00:00:00+00	408.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-02 00:00:00+00	407.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-03 00:00:00+00	404.60
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-06 00:00:00+00	406.63
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-07 00:00:00+00	410.98
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-08 00:00:00+00	412.86
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-09 00:00:00+00	411.05
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-10 00:00:00+00	407.04
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-13 00:00:00+00	407.24
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-14 00:00:00+00	410.96
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-15 00:00:00+00	412.17
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-16 00:00:00+00	409.70
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-17 00:00:00+00	405.10
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-20 00:00:00+00	404.06
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-21 00:00:00+00	407.41
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-22 00:00:00+00	408.25
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-23 00:00:00+00	405.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-24 00:00:00+00	400.59
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-27 00:00:00+00	399.45
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-28 00:00:00+00	402.85
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-29 00:00:00+00	403.73
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-04-30 00:00:00+00	401.01
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-01 00:00:00+00	396.34
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-04 00:00:00+00	396.38
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-05 00:00:00+00	400.22
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-06 00:00:00+00	401.54
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-07 00:00:00+00	399.27
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-08 00:00:00+00	395.14
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-11 00:00:00+00	397.24
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-12 00:00:00+00	401.77
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-13 00:00:00+00	403.72
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-14 00:00:00+00	402.07
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-15 00:00:00+00	398.60
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-18 00:00:00+00	402.92
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-19 00:00:00+00	408.10
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-20 00:00:00+00	410.61
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-21 00:00:00+00	409.48
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-22 00:00:00+00	406.52
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-25 00:00:00+00	412.41
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-26 00:00:00+00	417.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-27 00:00:00+00	420.71
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-28 00:00:00+00	419.75
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-05-29 00:00:00+00	416.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-01 00:00:00+00	423.19
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-02 00:00:00+00	428.66
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-03 00:00:00+00	431.22
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-04 00:00:00+00	429.98
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-05 00:00:00+00	426.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-08 00:00:00+00	432.18
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-09 00:00:00+00	437.17
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-10 00:00:00+00	439.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-11 00:00:00+00	437.26
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-12 00:00:00+00	433.53
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-15 00:00:00+00	437.00
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-16 00:00:00+00	441.28
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-17 00:00:00+00	442.47
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-18 00:00:00+00	439.78
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-19 00:00:00+00	435.29
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-22 00:00:00+00	436.84
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-23 00:00:00+00	440.46
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-24 00:00:00+00	440.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-25 00:00:00+00	437.59
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-26 00:00:00+00	432.52
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-29 00:00:00+00	432.87
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-06-30 00:00:00+00	436.13
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-01 00:00:00+00	436.27
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-02 00:00:00+00	432.61
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-03 00:00:00+00	427.34
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-06 00:00:00+00	427.78
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-07 00:00:00+00	431.13
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-08 00:00:00+00	431.37
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-09 00:00:00+00	427.86
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-10 00:00:00+00	422.86
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-13 00:00:00+00	424.72
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-14 00:00:00+00	428.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-15 00:00:00+00	429.31
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-16 00:00:00+00	426.33
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-17 00:00:00+00	421.96
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-20 00:00:00+00	426.10
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-21 00:00:00+00	430.68
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-22 00:00:00+00	432.09
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-23 00:00:00+00	429.78
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-24 00:00:00+00	426.12
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-27 00:00:00+00	432.60
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-28 00:00:00+00	437.84
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-29 00:00:00+00	439.80
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-30 00:00:00+00	438.02
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-07-31 00:00:00+00	434.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-03 00:00:00+00	442.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-04 00:00:00+00	448.45
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-05 00:00:00+00	450.62
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-06 00:00:00+00	448.96
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-07 00:00:00+00	445.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-10 00:00:00+00	454.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-11 00:00:00+00	459.56
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-12 00:00:00+00	461.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-13 00:00:00+00	459.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-14 00:00:00+00	456.07
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-17 00:00:00+00	463.11
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-18 00:00:00+00	467.94
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-19 00:00:00+00	469.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-20 00:00:00+00	466.42
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-21 00:00:00+00	462.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-24 00:00:00+00	467.38
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-25 00:00:00+00	471.43
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-26 00:00:00+00	471.79
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-27 00:00:00+00	468.22
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-28 00:00:00+00	463.37
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-08-31 00:00:00+00	466.40
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-01 00:00:00+00	469.75
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-02 00:00:00+00	469.40
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-03 00:00:00+00	465.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-04 00:00:00+00	459.74
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-07 00:00:00+00	461.65
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-08 00:00:00+00	464.66
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-09 00:00:00+00	463.98
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-10 00:00:00+00	459.48
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-11 00:00:00+00	453.94
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-14 00:00:00+00	456.13
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-15 00:00:00+00	459.29
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-16 00:00:00+00	458.76
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-17 00:00:00+00	454.50
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-18 00:00:00+00	449.32
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-21 00:00:00+00	453.18
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-22 00:00:00+00	456.91
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-23 00:00:00+00	456.94
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-24 00:00:00+00	453.28
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-25 00:00:00+00	448.81
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-28 00:00:00+00	455.16
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-29 00:00:00+00	459.66
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-09-30 00:00:00+00	460.40
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-01 00:00:00+00	457.46
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-02 00:00:00+00	453.77
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-05 00:00:00+00	462.53
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-06 00:00:00+00	467.68
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-07 00:00:00+00	468.98
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-08 00:00:00+00	466.56
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-09 00:00:00+00	463.39
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-12 00:00:00+00	473.63
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-13 00:00:00+00	479.03
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-14 00:00:00+00	480.48
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-15 00:00:00+00	478.14
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-16 00:00:00+00	475.05
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-19 00:00:00+00	485.29
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-20 00:00:00+00	490.46
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-21 00:00:00+00	491.54
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-22 00:00:00+00	488.78
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-23 00:00:00+00	485.27
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-26 00:00:00+00	494.11
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-27 00:00:00+00	498.61
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-28 00:00:00+00	498.92
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-29 00:00:00+00	495.37
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-10-30 00:00:00+00	491.11
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-02 00:00:00+00	497.75
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-03 00:00:00+00	501.39
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-04 00:00:00+00	500.80
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-05 00:00:00+00	496.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-06 00:00:00+00	491.30
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-09 00:00:00+00	495.89
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-10 00:00:00+00	498.81
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-11 00:00:00+00	497.49
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-12 00:00:00+00	492.40
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-13 00:00:00+00	486.80
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-16 00:00:00+00	490.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-17 00:00:00+00	492.97
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-18 00:00:00+00	491.36
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-19 00:00:00+00	486.07
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-20 00:00:00+00	480.43
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-23 00:00:00+00	484.48
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-24 00:00:00+00	487.30
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-25 00:00:00+00	485.92
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-26 00:00:00+00	480.95
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-27 00:00:00+00	475.76
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-11-30 00:00:00+00	481.74
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-01 00:00:00+00	485.18
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-02 00:00:00+00	484.44
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-03 00:00:00+00	480.15
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-04 00:00:00+00	475.76
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-07 00:00:00+00	484.41
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-08 00:00:00+00	488.66
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-09 00:00:00+00	488.66
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-10 00:00:00+00	485.14
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-11 00:00:00+00	481.57
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-14 00:00:00+00	492.70
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-15 00:00:00+00	497.58
6e7c837d-33f4-4c93-a4df-f956f537b551	2026-12-16 00:00:00+00	498.12
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-10 00:00:00+00	127.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-11 00:00:00+00	126.77
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-12 00:00:00+00	127.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-13 00:00:00+00	128.61
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-14 00:00:00+00	129.06
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-17 00:00:00+00	125.54
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-18 00:00:00+00	125.22
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-19 00:00:00+00	125.99
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-20 00:00:00+00	127.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-21 00:00:00+00	127.62
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-24 00:00:00+00	124.34
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-25 00:00:00+00	124.17
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-26 00:00:00+00	125.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-27 00:00:00+00	126.41
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-11-28 00:00:00+00	127.06
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-01 00:00:00+00	124.32
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-02 00:00:00+00	124.38
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-03 00:00:00+00	125.55
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-04 00:00:00+00	127.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-05 00:00:00+00	127.93
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-08 00:00:00+00	125.82
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-09 00:00:00+00	126.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-10 00:00:00+00	127.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-11 00:00:00+00	129.23
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-12 00:00:00+00	130.25
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-15 00:00:00+00	128.59
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-16 00:00:00+00	129.03
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-17 00:00:00+00	130.57
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-18 00:00:00+00	132.38
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-19 00:00:00+00	133.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-22 00:00:00+00	131.88
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-23 00:00:00+00	132.34
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-24 00:00:00+00	133.87
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-25 00:00:00+00	135.65
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-26 00:00:00+00	136.65
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-29 00:00:00+00	134.72
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-30 00:00:00+00	135.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2025-12-31 00:00:00+00	136.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-01 00:00:00+00	138.08
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-02 00:00:00+00	138.88
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-05 00:00:00+00	136.31
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-06 00:00:00+00	136.46
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-07 00:00:00+00	137.66
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-08 00:00:00+00	139.04
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-09 00:00:00+00	139.60
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-12 00:00:00+00	136.33
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-13 00:00:00+00	136.29
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-14 00:00:00+00	137.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-15 00:00:00+00	138.49
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-16 00:00:00+00	138.85
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-19 00:00:00+00	135.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-20 00:00:00+00	134.94
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-21 00:00:00+00	135.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-22 00:00:00+00	136.96
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-23 00:00:00+00	137.23
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-26 00:00:00+00	133.34
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-27 00:00:00+00	133.24
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-28 00:00:00+00	134.22
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-29 00:00:00+00	135.38
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-01-30 00:00:00+00	135.70
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-02 00:00:00+00	132.14
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-03 00:00:00+00	132.21
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-04 00:00:00+00	133.38
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-05 00:00:00+00	134.72
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-06 00:00:00+00	135.21
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-09 00:00:00+00	132.26
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-10 00:00:00+00	132.59
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-11 00:00:00+00	134.01
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-12 00:00:00+00	135.58
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-13 00:00:00+00	136.29
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-16 00:00:00+00	134.01
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-17 00:00:00+00	134.58
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-18 00:00:00+00	136.22
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-19 00:00:00+00	138.00
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-20 00:00:00+00	138.87
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-23 00:00:00+00	137.03
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-24 00:00:00+00	137.74
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-25 00:00:00+00	139.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-26 00:00:00+00	141.37
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-02-27 00:00:00+00	142.28
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-02 00:00:00+00	140.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-03 00:00:00+00	141.19
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-04 00:00:00+00	142.93
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-05 00:00:00+00	144.72
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-06 00:00:00+00	145.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-09 00:00:00+00	143.31
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-10 00:00:00+00	143.90
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-11 00:00:00+00	145.48
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-12 00:00:00+00	147.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-13 00:00:00+00	147.65
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-16 00:00:00+00	144.75
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-17 00:00:00+00	145.12
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-18 00:00:00+00	146.48
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-19 00:00:00+00	147.83
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-20 00:00:00+00	148.15
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-23 00:00:00+00	144.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-24 00:00:00+00	144.70
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-25 00:00:00+00	145.87
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-26 00:00:00+00	147.02
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-27 00:00:00+00	147.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-30 00:00:00+00	143.02
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-03-31 00:00:00+00	143.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-01 00:00:00+00	144.20
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-02 00:00:00+00	145.27
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-03 00:00:00+00	145.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-06 00:00:00+00	141.15
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-07 00:00:00+00	141.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-08 00:00:00+00	142.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-09 00:00:00+00	143.61
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-10 00:00:00+00	143.72
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-13 00:00:00+00	139.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-14 00:00:00+00	140.32
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-15 00:00:00+00	141.70
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-16 00:00:00+00	143.04
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-17 00:00:00+00	143.34
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-20 00:00:00+00	140.27
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-21 00:00:00+00	140.89
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-22 00:00:00+00	142.54
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-23 00:00:00+00	144.12
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-24 00:00:00+00	144.65
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-27 00:00:00+00	142.28
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-28 00:00:00+00	143.15
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-29 00:00:00+00	145.02
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-04-30 00:00:00+00	146.80
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-01 00:00:00+00	147.48
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-04 00:00:00+00	145.55
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-05 00:00:00+00	146.56
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-06 00:00:00+00	148.54
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-07 00:00:00+00	150.38
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-08 00:00:00+00	151.08
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-11 00:00:00+00	149.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-12 00:00:00+00	150.12
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-13 00:00:00+00	152.05
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-14 00:00:00+00	153.79
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-15 00:00:00+00	154.36
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-18 00:00:00+00	151.94
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-19 00:00:00+00	152.78
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-20 00:00:00+00	154.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-21 00:00:00+00	156.04
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-22 00:00:00+00	156.36
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-25 00:00:00+00	153.19
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-26 00:00:00+00	153.80
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-27 00:00:00+00	155.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-28 00:00:00+00	156.56
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-05-29 00:00:00+00	156.60
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-01 00:00:00+00	152.70
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-02 00:00:00+00	153.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-03 00:00:00+00	154.42
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-04 00:00:00+00	155.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-05 00:00:00+00	155.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-08 00:00:00+00	150.96
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-09 00:00:00+00	151.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-10 00:00:00+00	152.54
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-11 00:00:00+00	153.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-12 00:00:00+00	153.29
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-15 00:00:00+00	148.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-16 00:00:00+00	149.40
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-17 00:00:00+00	150.73
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-18 00:00:00+00	151.81
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-19 00:00:00+00	151.68
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-22 00:00:00+00	147.84
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-23 00:00:00+00	148.49
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-24 00:00:00+00	150.06
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-25 00:00:00+00	151.35
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-26 00:00:00+00	151.43
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-29 00:00:00+00	148.35
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-06-30 00:00:00+00	149.29
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-01 00:00:00+00	151.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-02 00:00:00+00	152.68
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-03 00:00:00+00	152.99
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-06 00:00:00+00	150.64
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-07 00:00:00+00	151.83
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-08 00:00:00+00	153.90
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-09 00:00:00+00	155.63
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-10 00:00:00+00	156.09
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-13 00:00:00+00	154.16
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-14 00:00:00+00	155.47
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-15 00:00:00+00	157.63
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-16 00:00:00+00	159.40
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-17 00:00:00+00	159.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-20 00:00:00+00	157.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-21 00:00:00+00	159.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-22 00:00:00+00	161.21
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-23 00:00:00+00	162.85
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-24 00:00:00+00	163.14
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-27 00:00:00+00	160.61
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-28 00:00:00+00	161.70
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-29 00:00:00+00	163.57
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-30 00:00:00+00	164.96
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-07-31 00:00:00+00	164.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-03 00:00:00+00	161.65
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-04 00:00:00+00	162.50
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-05 00:00:00+00	164.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-06 00:00:00+00	165.22
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-07 00:00:00+00	164.94
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-10 00:00:00+00	160.88
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-11 00:00:00+00	161.54
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-12 00:00:00+00	162.95
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-13 00:00:00+00	163.85
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-14 00:00:00+00	163.37
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-17 00:00:00+00	158.91
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-18 00:00:00+00	159.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-19 00:00:00+00	160.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-20 00:00:00+00	161.71
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-21 00:00:00+00	161.18
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-24 00:00:00+00	156.83
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-25 00:00:00+00	157.53
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-26 00:00:00+00	159.01
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-27 00:00:00+00	159.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-28 00:00:00+00	159.56
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-08-31 00:00:00+00	155.78
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-01 00:00:00+00	156.74
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-02 00:00:00+00	158.46
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-03 00:00:00+00	159.66
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-04 00:00:00+00	159.48
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-07 00:00:00+00	156.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-08 00:00:00+00	157.79
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-09 00:00:00+00	159.79
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-10 00:00:00+00	161.25
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-11 00:00:00+00	161.31
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-14 00:00:00+00	159.11
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-15 00:00:00+00	160.62
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-16 00:00:00+00	162.85
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-17 00:00:00+00	164.48
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-18 00:00:00+00	164.68
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-21 00:00:00+00	162.87
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-22 00:00:00+00	164.49
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-23 00:00:00+00	166.78
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-24 00:00:00+00	168.42
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-25 00:00:00+00	168.60
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-28 00:00:00+00	166.66
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-29 00:00:00+00	168.21
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-09-30 00:00:00+00	170.39
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-01 00:00:00+00	171.88
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-02 00:00:00+00	171.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-05 00:00:00+00	169.32
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-06 00:00:00+00	170.67
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-07 00:00:00+00	172.61
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-08 00:00:00+00	173.82
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-09 00:00:00+00	173.50
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-12 00:00:00+00	170.13
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-13 00:00:00+00	171.22
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-14 00:00:00+00	172.88
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-15 00:00:00+00	173.80
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-16 00:00:00+00	173.18
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-19 00:00:00+00	169.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-20 00:00:00+00	169.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-21 00:00:00+00	171.43
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-22 00:00:00+00	172.14
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-23 00:00:00+00	171.32
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-26 00:00:00+00	166.87
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-27 00:00:00+00	167.73
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-28 00:00:00+00	169.16
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-29 00:00:00+00	169.82
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-10-30 00:00:00+00	168.98
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-02 00:00:00+00	164.73
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-03 00:00:00+00	165.72
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-04 00:00:00+00	167.28
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-05 00:00:00+00	168.09
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-06 00:00:00+00	167.39
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-09 00:00:00+00	163.80
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-10 00:00:00+00	165.07
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-11 00:00:00+00	166.90
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-12 00:00:00+00	167.95
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-13 00:00:00+00	167.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-16 00:00:00+00	164.80
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-17 00:00:00+00	166.39
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-18 00:00:00+00	168.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-19 00:00:00+00	169.83
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-20 00:00:00+00	169.62
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-23 00:00:00+00	167.69
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-24 00:00:00+00	169.52
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-25 00:00:00+00	171.85
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-26 00:00:00+00	173.33
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-27 00:00:00+00	173.25
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-11-30 00:00:00+00	171.68
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-01 00:00:00+00	173.60
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-02 00:00:00+00	175.97
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-03 00:00:00+00	177.43
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-04 00:00:00+00	177.30
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-07 00:00:00+00	175.53
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-08 00:00:00+00	177.36
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-09 00:00:00+00	179.59
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-10 00:00:00+00	180.86
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-11 00:00:00+00	180.51
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-14 00:00:00+00	178.08
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-15 00:00:00+00	179.67
1b5d23ce-55bb-4e1d-8741-f72294cae55b	2026-12-16 00:00:00+00	179.67
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-10 00:00:00+00	344.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-11 00:00:00+00	348.18
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-12 00:00:00+00	348.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-13 00:00:00+00	346.38
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-14 00:00:00+00	343.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-17 00:00:00+00	350.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-18 00:00:00+00	352.97
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-19 00:00:00+00	352.75
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-20 00:00:00+00	349.92
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-21 00:00:00+00	346.82
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-24 00:00:00+00	351.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-25 00:00:00+00	353.77
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-26 00:00:00+00	352.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-27 00:00:00+00	349.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-11-28 00:00:00+00	345.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-01 00:00:00+00	349.51
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-02 00:00:00+00	351.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-03 00:00:00+00	350.16
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-04 00:00:00+00	346.44
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-05 00:00:00+00	342.62
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-08 00:00:00+00	345.99
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-09 00:00:00+00	347.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-10 00:00:00+00	346.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-11 00:00:00+00	342.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-12 00:00:00+00	339.22
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-15 00:00:00+00	343.49
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-16 00:00:00+00	345.62
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-17 00:00:00+00	344.72
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-18 00:00:00+00	341.41
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-19 00:00:00+00	338.21
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-22 00:00:00+00	344.20
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-23 00:00:00+00	346.87
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-24 00:00:00+00	346.49
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-25 00:00:00+00	343.72
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-26 00:00:00+00	341.12
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-29 00:00:00+00	349.05
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-30 00:00:00+00	352.26
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2025-12-31 00:00:00+00	352.37
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-01 00:00:00+00	350.08
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-02 00:00:00+00	347.98
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-05 00:00:00+00	357.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-06 00:00:00+00	360.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-07 00:00:00+00	361.23
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-08 00:00:00+00	359.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-09 00:00:00+00	357.26
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-12 00:00:00+00	367.08
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-13 00:00:00+00	370.56
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-14 00:00:00+00	370.76
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-15 00:00:00+00	368.50
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-16 00:00:00+00	366.43
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-19 00:00:00+00	375.55
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-20 00:00:00+00	378.62
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-21 00:00:00+00	378.32
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-22 00:00:00+00	375.55
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-23 00:00:00+00	372.99
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-26 00:00:00+00	380.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-27 00:00:00+00	383.01
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-28 00:00:00+00	382.03
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-29 00:00:00+00	378.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-01-30 00:00:00+00	375.41
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-02 00:00:00+00	381.30
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-03 00:00:00+00	383.10
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-04 00:00:00+00	381.49
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-05 00:00:00+00	377.45
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-06 00:00:00+00	373.77
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-09 00:00:00+00	378.52
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-10 00:00:00+00	379.94
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-11 00:00:00+00	377.96
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-12 00:00:00+00	373.63
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-13 00:00:00+00	369.78
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-16 00:00:00+00	374.46
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-17 00:00:00+00	375.87
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-18 00:00:00+00	373.92
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-19 00:00:00+00	369.70
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-20 00:00:00+00	366.07
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-23 00:00:00+00	371.85
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-24 00:00:00+00	373.64
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-25 00:00:00+00	372.08
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-26 00:00:00+00	368.31
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-02-27 00:00:00+00	365.23
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-02 00:00:00+00	372.94
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-03 00:00:00+00	375.31
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-04 00:00:00+00	374.31
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-05 00:00:00+00	371.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-06 00:00:00+00	368.74
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-09 00:00:00+00	378.50
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-10 00:00:00+00	381.43
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-11 00:00:00+00	380.93
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-12 00:00:00+00	378.27
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-13 00:00:00+00	376.38
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-16 00:00:00+00	387.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-17 00:00:00+00	390.79
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-18 00:00:00+00	390.51
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-19 00:00:00+00	388.02
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-20 00:00:00+00	386.32
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-23 00:00:00+00	397.82
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-24 00:00:00+00	400.91
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-25 00:00:00+00	400.42
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-26 00:00:00+00	397.70
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-27 00:00:00+00	395.78
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-30 00:00:00+00	406.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-03-31 00:00:00+00	408.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-01 00:00:00+00	407.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-02 00:00:00+00	404.60
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-03 00:00:00+00	402.12
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-06 00:00:00+00	410.98
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-07 00:00:00+00	412.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-08 00:00:00+00	411.05
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-09 00:00:00+00	407.04
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-10 00:00:00+00	403.91
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-13 00:00:00+00	410.96
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-14 00:00:00+00	412.17
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-15 00:00:00+00	409.70
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-16 00:00:00+00	405.10
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-17 00:00:00+00	401.49
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-20 00:00:00+00	407.41
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-21 00:00:00+00	408.25
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-22 00:00:00+00	405.44
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-23 00:00:00+00	400.59
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-24 00:00:00+00	396.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-27 00:00:00+00	402.85
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-28 00:00:00+00	403.73
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-29 00:00:00+00	401.01
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-04-30 00:00:00+00	396.34
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-01 00:00:00+00	392.92
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-04 00:00:00+00	400.22
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-05 00:00:00+00	401.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-06 00:00:00+00	399.27
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-07 00:00:00+00	395.14
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-08 00:00:00+00	392.35
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-11 00:00:00+00	401.77
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-12 00:00:00+00	403.72
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-13 00:00:00+00	402.07
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-14 00:00:00+00	398.60
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-15 00:00:00+00	396.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-18 00:00:00+00	408.10
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-19 00:00:00+00	410.61
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-20 00:00:00+00	409.48
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-21 00:00:00+00	406.52
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-22 00:00:00+00	405.01
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-25 00:00:00+00	417.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-26 00:00:00+00	420.71
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-27 00:00:00+00	419.75
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-28 00:00:00+00	416.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-05-29 00:00:00+00	415.59
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-01 00:00:00+00	428.66
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-02 00:00:00+00	431.22
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-03 00:00:00+00	429.98
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-04 00:00:00+00	426.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-05 00:00:00+00	425.25
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-08 00:00:00+00	437.17
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-09 00:00:00+00	439.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-10 00:00:00+00	437.26
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-11 00:00:00+00	433.53
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-12 00:00:00+00	431.28
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-15 00:00:00+00	441.28
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-16 00:00:00+00	442.47
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-17 00:00:00+00	439.78
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-18 00:00:00+00	435.29
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-19 00:00:00+00	432.37
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-22 00:00:00+00	440.46
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-23 00:00:00+00	440.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-24 00:00:00+00	437.59
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-25 00:00:00+00	432.52
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-26 00:00:00+00	429.13
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-29 00:00:00+00	436.13
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-06-30 00:00:00+00	436.27
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-01 00:00:00+00	432.61
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-02 00:00:00+00	427.34
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-03 00:00:00+00	423.90
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-06 00:00:00+00	431.13
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-07 00:00:00+00	431.37
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-08 00:00:00+00	427.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-09 00:00:00+00	422.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-10 00:00:00+00	419.82
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-13 00:00:00+00	428.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-14 00:00:00+00	429.31
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-15 00:00:00+00	426.33
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-16 00:00:00+00	421.96
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-17 00:00:00+00	419.63
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-20 00:00:00+00	430.68
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-21 00:00:00+00	432.09
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-22 00:00:00+00	429.78
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-23 00:00:00+00	426.12
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-24 00:00:00+00	424.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-27 00:00:00+00	437.84
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-28 00:00:00+00	439.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-29 00:00:00+00	438.02
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-30 00:00:00+00	434.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-07-31 00:00:00+00	433.89
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-03 00:00:00+00	448.45
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-04 00:00:00+00	450.62
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-05 00:00:00+00	448.96
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-06 00:00:00+00	445.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-07 00:00:00+00	445.08
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-10 00:00:00+00	459.56
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-11 00:00:00+00	461.44
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-12 00:00:00+00	459.44
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-13 00:00:00+00	456.07
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-14 00:00:00+00	454.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-17 00:00:00+00	467.94
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-18 00:00:00+00	469.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-19 00:00:00+00	466.42
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-20 00:00:00+00	462.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-21 00:00:00+00	460.48
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-24 00:00:00+00	471.43
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-25 00:00:00+00	471.79
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-26 00:00:00+00	468.22
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-27 00:00:00+00	463.37
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-28 00:00:00+00	460.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-08-31 00:00:00+00	469.75
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-01 00:00:00+00	469.40
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-02 00:00:00+00	465.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-03 00:00:00+00	459.74
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-04 00:00:00+00	456.73
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-07 00:00:00+00	464.66
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-08 00:00:00+00	463.98
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-09 00:00:00+00	459.48
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-10 00:00:00+00	453.94
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-11 00:00:00+00	450.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-14 00:00:00+00	459.29
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-15 00:00:00+00	458.76
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-16 00:00:00+00	454.50
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-17 00:00:00+00	449.32
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-18 00:00:00+00	446.82
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-21 00:00:00+00	456.91
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-22 00:00:00+00	456.94
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-23 00:00:00+00	453.28
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-24 00:00:00+00	448.81
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-25 00:00:00+00	447.12
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-28 00:00:00+00	459.66
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-29 00:00:00+00	460.40
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-09-30 00:00:00+00	457.46
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-01 00:00:00+00	453.77
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-02 00:00:00+00	452.90
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-05 00:00:00+00	467.68
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-06 00:00:00+00	468.98
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-07 00:00:00+00	466.56
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-08 00:00:00+00	463.39
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-09 00:00:00+00	463.07
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-12 00:00:00+00	479.03
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-13 00:00:00+00	480.48
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-14 00:00:00+00	478.14
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-15 00:00:00+00	475.05
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-16 00:00:00+00	474.81
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-19 00:00:00+00	490.46
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-20 00:00:00+00	491.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-21 00:00:00+00	488.78
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-22 00:00:00+00	485.27
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-23 00:00:00+00	484.62
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-26 00:00:00+00	498.61
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-27 00:00:00+00	498.92
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-28 00:00:00+00	495.37
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-29 00:00:00+00	491.11
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-10-30 00:00:00+00	489.74
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-02 00:00:00+00	501.39
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-03 00:00:00+00	500.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-04 00:00:00+00	496.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-05 00:00:00+00	491.30
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-06 00:00:00+00	489.23
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-09 00:00:00+00	498.81
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-10 00:00:00+00	497.49
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-11 00:00:00+00	492.40
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-12 00:00:00+00	486.80
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-13 00:00:00+00	484.33
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-16 00:00:00+00	492.97
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-17 00:00:00+00	491.36
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-18 00:00:00+00	486.07
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-19 00:00:00+00	480.43
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-20 00:00:00+00	478.05
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-23 00:00:00+00	487.30
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-24 00:00:00+00	485.92
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-25 00:00:00+00	480.95
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-26 00:00:00+00	475.76
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-27 00:00:00+00	473.97
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-11-30 00:00:00+00	485.18
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-01 00:00:00+00	484.44
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-02 00:00:00+00	480.15
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-03 00:00:00+00	475.76
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-04 00:00:00+00	474.86
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-07 00:00:00+00	488.66
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-08 00:00:00+00	488.66
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-09 00:00:00+00	485.14
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-10 00:00:00+00	481.57
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-11 00:00:00+00	481.54
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-14 00:00:00+00	497.58
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-15 00:00:00+00	498.12
9bf92a89-a3ac-43d1-b46c-8824a1b96f7f	2026-12-16 00:00:00+00	498.12
\.


--
-- Data for Name: markets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.markets (market_id, market_symbol) FROM stdin;
65d0e4a9-d017-4560-a887-bd1305b826a5	US
b57fb368-bdf4-43f7-836f-4f566891f4e9	IN
2a842ab4-91b9-44ca-8971-c3db02e59339	UK
69ffa8e8-7da8-4b32-ade0-bba926a06866	CRYPTO
0db01943-12bf-4fce-92b7-92139c54eae2	FX
\.


--
-- Data for Name: news_articles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.news_articles (news_id, headline, source, published_at, url) FROM stdin;
c8b96a39-a21d-42b7-a7b6-d1656df84f1a	Chipmakers lead Nasdaq to new highs	Bloomberg	2026-12-15 15:03:42.88957+00	\N
4ebcef1f-f67d-40d5-be03-dab1650416e3	Retail sales beat forecasts ahead of the holidays	Reuters	2026-12-12 20:03:42.88957+00	\N
03f9549b-a402-4e32-aec6-3775795f6f64	Earnings season: what investors should watch	CNBC	2026-12-14 20:03:42.88957+00	\N
9695fe33-d899-4253-9643-507f186cfb73	Fed signals steady rates through next quarter	Reuters	2026-12-15 17:03:42.88957+00	\N
c881550a-9366-4aec-bd4e-456b64a87637	Oil slips as supply concerns ease	Financial Times	2026-12-13 20:03:42.88957+00	\N
214697ab-8566-48c7-bf74-5180af5de65b	Tech stocks rally as inflation cools	MarketWatch	2026-12-15 19:03:42.88957+00	\N
\.


--
-- Data for Name: order_events; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.order_events (event_id, account_id, trade_date, settlement_date, amount, instrument_id, quantity, side, status, order_id) FROM stdin;
cb31e4fc-5970-48e4-ab66-887913083448	d0611598-517d-4901-91a8-b87bfe92fbb1	2026-12-16 20:39:14.603236+00	2026-12-16 20:39:45.505563+00	247.95	2bf48323-d9eb-4b44-942b-38914a691008	15	BUY	FILLED	071c65ee-bb0e-48f0-a9ec-b4f23b6e191a
d34f8135-1e03-4270-a1ba-656f16026722	d0611598-517d-4901-91a8-b87bfe92fbb1	2026-12-16 21:35:33.571173+00	2026-12-16 21:36:04.330179+00	1632.85	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	5	BUY	FILLED	e6de7054-b55f-4e6c-b2d3-37385516d36d
265eea5a-3e98-46f5-beeb-474d4020867c	0efd5c32-bcca-4231-b051-5b5ab6a21b84	2026-12-17 01:44:30.652764+00	2026-12-17 01:45:00.753583+00	44820.00000	4d344b18-1395-473b-b790-6d29e5fe71af	1000000	BUY	FILLED	4da3900d-076d-4f62-a0ec-7b37f6b21986
69e06c24-b7bd-4768-a2e3-4e0bab782e65	d2ea7e9a-db84-4459-8f7b-69897b09c44b	2026-12-17 01:46:37.603283+00	2026-12-17 01:47:08.075487+00	326570000.00	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	1000000	BUY	FILLED	2c46d6d5-5f42-43ef-8ecd-37db6b9401c6
b3938955-8341-49f1-bc01-5ebf63f648c0	294d2e53-429a-41e2-bcde-9b2cefbf51e8	2026-12-17 01:47:03.222457+00	2026-12-17 01:47:33.738016+00	6204830000.00	4c9ddb55-e94c-4697-bf56-ce7e53b6fd23	19000000	BUY	FILLED	aee8865f-4e66-4efd-bf90-566b058822b7
aaa4d19a-657c-42fc-b6e1-f19702c773e5	fc08d227-30bb-46b2-a011-da9bb04e0f34	2026-12-17 02:02:16.666471+00	2026-12-17 02:02:46.786554+00	327.50	cd851ef5-0c2a-496f-bcb0-00507df0e8b3	50	BUY	FILLED	6482c50f-b08a-40c7-9f99-4fb442b79852
\.


--
-- Data for Name: order_status_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.order_status_history (history_id, order_id, status, changed_at) FROM stdin;
3f6efdf2-3796-4f8e-9062-2b2da6ae9fcc	071c65ee-bb0e-48f0-a9ec-b4f23b6e191a	SUBMITTED	2026-12-16 20:39:14.608603+00
aceab4b7-5a6c-43b1-a920-5ba1c273a04e	071c65ee-bb0e-48f0-a9ec-b4f23b6e191a	ACCEPTED	2026-12-16 20:39:45.499513+00
2838205e-ec5a-4132-8fda-694eca61bd86	071c65ee-bb0e-48f0-a9ec-b4f23b6e191a	FILLED	2026-12-16 20:39:45.50557+00
b6ea2acb-0cb4-4025-a011-4102a7a34f23	e6de7054-b55f-4e6c-b2d3-37385516d36d	SUBMITTED	2026-12-16 21:35:33.618742+00
a1a8928b-75bf-4ac7-bee9-8fbe904e9355	e6de7054-b55f-4e6c-b2d3-37385516d36d	ACCEPTED	2026-12-16 21:36:04.325668+00
f4e6de46-284e-4532-88ee-42995158efa2	e6de7054-b55f-4e6c-b2d3-37385516d36d	FILLED	2026-12-16 21:36:04.330183+00
33354af9-da03-4fe2-8cde-b7281de263a4	4da3900d-076d-4f62-a0ec-7b37f6b21986	SUBMITTED	2026-12-17 01:44:30.656526+00
14e54759-7700-40cc-aefc-3c993ea1a687	4da3900d-076d-4f62-a0ec-7b37f6b21986	ACCEPTED	2026-12-17 01:45:00.751985+00
a43e098e-5f95-447a-8e41-870f563d0e6f	4da3900d-076d-4f62-a0ec-7b37f6b21986	FILLED	2026-12-17 01:45:00.753587+00
968af71c-3219-41c0-9ab2-472037cd5610	2c46d6d5-5f42-43ef-8ecd-37db6b9401c6	SUBMITTED	2026-12-17 01:46:37.605465+00
4bf98cd2-68cb-4b9b-9b40-2bd86cf81945	aee8865f-4e66-4efd-bf90-566b058822b7	SUBMITTED	2026-12-17 01:47:03.226602+00
cb24cdab-4f0d-4a8a-a5da-f8e2facaa973	2c46d6d5-5f42-43ef-8ecd-37db6b9401c6	ACCEPTED	2026-12-17 01:47:08.074712+00
082a7dca-fcf5-43d8-940c-5cb03cae4900	2c46d6d5-5f42-43ef-8ecd-37db6b9401c6	FILLED	2026-12-17 01:47:08.075489+00
e746efa9-39c0-4afa-bdd8-be988e563bdc	aee8865f-4e66-4efd-bf90-566b058822b7	ACCEPTED	2026-12-17 01:47:33.73131+00
0535c641-b3a5-483a-827c-cc88005da9d9	aee8865f-4e66-4efd-bf90-566b058822b7	FILLED	2026-12-17 01:47:33.738019+00
800dfcfa-8806-4bfd-b127-0f938043c232	6482c50f-b08a-40c7-9f99-4fb442b79852	SUBMITTED	2026-12-17 02:02:16.668872+00
d54e54e0-40fa-4754-822d-6ea4ca7da909	6482c50f-b08a-40c7-9f99-4fb442b79852	ACCEPTED	2026-12-17 02:02:46.785983+00
5ff779a1-9e4f-4b1c-8de9-9eea5976c8f6	6482c50f-b08a-40c7-9f99-4fb442b79852	FILLED	2026-12-17 02:02:46.786555+00
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.orders (order_id, account_id, instrument_id, side, quantity, status, trade_date, settlement_currency) FROM stdin;
\.


--
-- Data for Name: stock_exchanges; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.stock_exchanges (exchange_id, name, market_id, region, currency) FROM stdin;
84f9b6b1-36cb-4e0a-8870-b626938caf9a	NASDAQ	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
78229f55-a5e7-4d56-80ad-b42a2d22304d	NYSE	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
19045ae9-fb5b-40fe-b7c8-db8611729bd2	NSE	b57fb368-bdf4-43f7-836f-4f566891f4e9	IN	INR
4ba3d002-d2e9-47c1-8d71-bf963117babb	BSE	b57fb368-bdf4-43f7-836f-4f566891f4e9	IN	INR
3a8db2d8-9338-46c4-8843-0d67fff0e740	LSE	2a842ab4-91b9-44ca-8971-c3db02e59339	UK	GBP
2d45ddda-336b-420b-9e1b-3f16fcd571f8	NasdaqCM	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
d0e72bda-a80b-4248-8822-8282d3b87d08	NasdaqGM	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
128f07df-b765-42cb-9420-3ffc8145ecc9	NasdaqGS	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
258bd190-fdf8-4958-8fab-fe6ca772615b	OTC Markets OTCPK	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
db939731-a169-4b75-b7e3-c5f65b75881a	OTC Markets OTCQX	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
a6ad5c71-c962-4662-9a77-f56585b60e82	OTC Markets OTCID	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
7748d5ad-dd5e-4e44-b774-2f71cafc93c8	OTC Markets OTCQB	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
aa32f4fc-dbf2-4d7e-8d8d-5cfd5ada68df	Cboe US	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
fcfd27a1-dbec-4e05-a594-79f64a9ece2d	NYSE American	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
e3092bbf-e45c-43f6-91d6-294e26f2dc6b	NYSEArca	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
e9ee4bb9-214e-4d72-90a1-d4a3879aa4da	Nasdaq	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
7afb80cc-cbef-4c33-bafc-fa24ad5388c4	YHD	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
dcf7f292-7e49-40a1-a0c1-ed5db7f63b9b	OTC Markets Grey	65d0e4a9-d017-4560-a887-bd1305b826a5	US	USD
7f550406-f016-435f-85ae-a6f0244d046c	FX	0db01943-12bf-4fce-92b7-92139c54eae2	FX	USD
a21cedd8-7dfb-4092-96d5-0eb72e19a08e	CRYPTO	69ffa8e8-7da8-4b32-ade0-bba926a06866	CRYPTO	USD
\.


--
-- Data for Name: user_settings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_settings (user_id, default_currency, default_market_id, jumpscares, jumpscare_min_delay_seconds, jumpscare_max_delay_seconds, volume, muted) FROM stdin;
c108544a-6df8-461d-af26-87628c796608	USD	\N	f	180	600	80	f
831edc1e-62ec-45c0-9118-eaf5fca78484	USD	65d0e4a9-d017-4560-a887-bd1305b826a5	f	180	600	80	f
16655ff0-d04a-4423-9e79-db21d33c009a	USD	65d0e4a9-d017-4560-a887-bd1305b826a5	t	180	600	80	f
90228782-ff8f-4ffb-a6cb-312d94d672b8	USD	65d0e4a9-d017-4560-a887-bd1305b826a5	f	1	2	17	f
b583c554-f76b-43fd-a4be-fd27effd60dc	USD	69ffa8e8-7da8-4b32-ade0-bba926a06866	t	1	2	41	f
6930264f-a021-40ed-a4b4-9858c332905b	USD	65d0e4a9-d017-4560-a887-bd1305b826a5	f	180	600	80	f
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (user_id, username, email, hashed_password, session_version, role) FROM stdin;
c108544a-6df8-461d-af26-87628c796608	admin	admin@example.com	$2a$10$GIi79bVuUUOILDeQM3GFluufMD2GW13QAeNiEaA3RikS6QzOELjc6	0	ADMIN
831edc1e-62ec-45c0-9118-eaf5fca78484	testuser1	testuser1@example.com	$2b$10$bHl6M7WSFXtMcXAZ7mUY2udSWU3vLL/eP9uVEo4a08NaUoasGMbzu	0	USER
62035715-5708-4148-9334-13bf47cc6cba	testuser2	testuser2@example.com	$2b$10$TTz0xFW7Jqa8HKaKnFwhb.FdJcLO4T42/QhlYYWf9tm66EDdqSgEW	0	USER
19001fb6-c696-45f2-932d-98c4e32b0550	norbertshema	norbertshddema@gmail.com	$2b$10$PO7G9iQLkJ/.rpxKYxVGtO/of0cIWbVoB798ksMxnUDemQqpZ4LRK	0	USER
fc4f7db1-a146-47d9-a20e-e18902b39f4c	norbertshemat	norbertshema@gmail.com	$2b$10$3a2d7Do5kBCBNysBg8fRnOt6X5Dg5ZTbjVmMton7odDvvW/gnSAMy	0	USER
e25737f0-0ddb-4246-9680-18029b14cb58	sh	sh@gmail.com	$2b$10$Q3JcC32qA8arlWoToFwxQ.91EwE/M4R8kjNWBHZ1Q6DJxd7s261eC	0	USER
b583c554-f76b-43fd-a4be-fd27effd60dc	parth	parth@gmail.com	$2b$10$7TluXGqppP4MHsTBbXTLfOQzkhmkvaOFm2unekHXgduCFj.8kjHLe	0	USER
de0e0ff4-64a6-471c-b5ad-d1752cbd81a2	usertesting	usertest123@gmail.com	$2b$10$JoQkPD773apmMYVWjCcp2urR8WRuvt1OEwbsIIBUtM7oerBAyjsbm	0	USER
90228782-ff8f-4ffb-a6cb-312d94d672b8	a	a@a.com	$2b$10$NBErhwdMcD7yk6.yeweN6O32AdKQV3lsCXzSmIwfGWFCg0Kr4E5kG	0	USER
16655ff0-d04a-4423-9e79-db21d33c009a	victor.wemby	v@gmail.com	$2b$10$oGn/Qa0PlY64XE37re2gY.wnv46TzLtixSS9IOz3PPy0x5GCnQ39G	0	USER
b53db837-3332-480b-97db-06ac917bee50	ekim	ekim@email.com	$2b$10$8QCYtk/AdXKhSc/e/QLOzOZMTdjfkPwwBEhk5V7J2unJeVGVzUZly	0	USER
6930264f-a021-40ed-a4b4-9858c332905b	trade	trade@example.com	$2b$10$ZgbgpynDuN2JztKqzQ5f/u/1FuTjSl56Wvt7RGNOQKFTFwyjh5qG2	0	USER
\.


--
-- Name: account_balances account_balances_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_balances
    ADD CONSTRAINT account_balances_pkey PRIMARY KEY (account_id, currency);


--
-- Name: accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (account_id);


--
-- Name: cash_movements cash_movements_order_event_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_movements
    ADD CONSTRAINT cash_movements_order_event_id_key UNIQUE (order_event_id);


--
-- Name: cash_movements cash_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_movements
    ADD CONSTRAINT cash_movements_pkey PRIMARY KEY (movement_id);


--
-- Name: companies companies_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_pkey PRIMARY KEY (company_id);


--
-- Name: holdings holdings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holdings
    ADD CONSTRAINT holdings_pkey PRIMARY KEY (holding_id);


--
-- Name: instruments instruments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.instruments
    ADD CONSTRAINT instruments_pkey PRIMARY KEY (instrument_id);


--
-- Name: login_attempts login_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.login_attempts
    ADD CONSTRAINT login_attempts_pkey PRIMARY KEY (attempt_key);


--
-- Name: market_prices market_prices_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.market_prices
    ADD CONSTRAINT market_prices_pkey PRIMARY KEY (instrument_id, price_date);


--
-- Name: markets markets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.markets
    ADD CONSTRAINT markets_pkey PRIMARY KEY (market_id);


--
-- Name: news_articles news_articles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.news_articles
    ADD CONSTRAINT news_articles_pkey PRIMARY KEY (news_id);


--
-- Name: order_events order_events_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_pkey PRIMARY KEY (event_id);


--
-- Name: order_status_history order_status_history_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.order_status_history
    ADD CONSTRAINT order_status_history_pkey PRIMARY KEY (history_id);


--
-- Name: orders orders_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (order_id);


--
-- Name: stock_exchanges stock_exchanges_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.stock_exchanges
    ADD CONSTRAINT stock_exchanges_pkey PRIMARY KEY (exchange_id);


--
-- Name: user_settings user_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_settings
    ADD CONSTRAINT user_settings_pkey PRIMARY KEY (user_id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (user_id);


--
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- Name: idx_cash_movements_account_occurred_at; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_cash_movements_account_occurred_at ON public.cash_movements USING btree (account_id, occurred_at);


--
-- Name: idx_order_status_history_order; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_order_status_history_order ON public.order_status_history USING btree (order_id);


--
-- Name: instruments_exchange_symbol_uidx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX instruments_exchange_symbol_uidx ON public.instruments USING btree (exchange_id, symbol);


--
-- Name: login_attempts_last_seen_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX login_attempts_last_seen_idx ON public.login_attempts USING btree (last_seen);


--
-- Name: news_articles_published_at_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX news_articles_published_at_idx ON public.news_articles USING btree (published_at DESC);


--
-- Name: account_balances account_balances_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.account_balances
    ADD CONSTRAINT account_balances_account_id_fkey FOREIGN KEY (account_id) REFERENCES public.accounts(account_id);


--
-- Name: accounts accounts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id);


--
-- Name: cash_movements cash_movements_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_movements
    ADD CONSTRAINT cash_movements_account_id_fkey FOREIGN KEY (account_id) REFERENCES public.accounts(account_id);


--
-- Name: cash_movements cash_movements_order_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cash_movements
    ADD CONSTRAINT cash_movements_order_event_id_fkey FOREIGN KEY (order_event_id) REFERENCES public.order_events(event_id);


--
-- Name: companies companies_market_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_market_id_fkey FOREIGN KEY (market_id) REFERENCES public.markets(market_id);


--
-- Name: holdings holdings_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holdings
    ADD CONSTRAINT holdings_account_id_fkey FOREIGN KEY (account_id) REFERENCES public.accounts(account_id);


--
-- Name: holdings holdings_instrument_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.holdings
    ADD CONSTRAINT holdings_instrument_id_fkey FOREIGN KEY (instrument_id) REFERENCES public.instruments(instrument_id);


--
-- Name: instruments instruments_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.instruments
    ADD CONSTRAINT instruments_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(company_id);


--
-- Name: instruments instruments_exchange_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.instruments
    ADD CONSTRAINT instruments_exchange_id_fkey FOREIGN KEY (exchange_id) REFERENCES public.stock_exchanges(exchange_id);


--
-- Name: market_prices market_prices_instrument_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.market_prices
    ADD CONSTRAINT market_prices_instrument_id_fkey FOREIGN KEY (instrument_id) REFERENCES public.instruments(instrument_id);


--
-- Name: order_events order_events_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_account_id_fkey FOREIGN KEY (account_id) REFERENCES public.accounts(account_id);


--
-- Name: order_events order_events_instrument_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_instrument_id_fkey FOREIGN KEY (instrument_id) REFERENCES public.instruments(instrument_id);


--
-- Name: orders orders_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_account_id_fkey FOREIGN KEY (account_id) REFERENCES public.accounts(account_id);


--
-- Name: orders orders_instrument_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_instrument_id_fkey FOREIGN KEY (instrument_id) REFERENCES public.instruments(instrument_id);


--
-- Name: stock_exchanges stock_exchanges_market_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.stock_exchanges
    ADD CONSTRAINT stock_exchanges_market_id_fkey FOREIGN KEY (market_id) REFERENCES public.markets(market_id);


--
-- Name: user_settings user_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_settings
    ADD CONSTRAINT user_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id);


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

GRANT USAGE ON SCHEMA public TO nasduq_app;
GRANT USAGE ON SCHEMA public TO "123456789";


--
-- Name: TABLE account_balances; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.account_balances TO nasduq_app;


--
-- Name: TABLE accounts; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.accounts TO nasduq_app;


--
-- Name: TABLE cash_movements; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.cash_movements TO nasduq_app;


--
-- Name: TABLE companies; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.companies TO nasduq_app;


--
-- Name: TABLE holdings; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.holdings TO nasduq_app;


--
-- Name: TABLE instruments; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.instruments TO nasduq_app;
GRANT SELECT ON TABLE public.instruments TO "123456789";


--
-- Name: TABLE login_attempts; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.login_attempts TO nasduq_app;


--
-- Name: TABLE market_prices; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.market_prices TO nasduq_app;


--
-- Name: TABLE markets; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.markets TO nasduq_app;
GRANT SELECT ON TABLE public.markets TO "123456789";


--
-- Name: TABLE news_articles; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_articles TO nasduq_app;


--
-- Name: TABLE order_events; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_events TO nasduq_app;
GRANT SELECT ON TABLE public.order_events TO "123456789";


--
-- Name: TABLE order_status_history; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_status_history TO nasduq_app;


--
-- Name: TABLE orders; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.orders TO nasduq_app;


--
-- Name: TABLE stock_exchanges; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.stock_exchanges TO nasduq_app;
GRANT SELECT ON TABLE public.stock_exchanges TO "123456789";


--
-- Name: TABLE user_settings; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_settings TO nasduq_app;


--
-- Name: TABLE users; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.users TO nasduq_app;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO nasduq_app;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT,INSERT,DELETE,UPDATE ON TABLES TO nasduq_app;


--
-- PostgreSQL database dump complete
--

\unrestrict KcsSWzke1EscvpsLYFD6FdEmYRPvmNSZaVP2GCrhHxCxLBVcfjd3DCBfVfkw16z

