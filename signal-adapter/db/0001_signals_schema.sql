-- 0001_signals_schema.sql
-- The ONLY contract between QTF's decision layer and its execution layer.
--
-- TradingAgents (decision) writes one row per decision here.
-- A Freqtrade strategy (execution) reads the latest non-expired row per symbol
-- and follows `side` above a conviction threshold. `flat` or an expired row
-- (valid_until < now) => no entry. Dry-run desk only.
--
-- No alpha logic and no exchange calls live in this contract. It is a data handoff.
--
-- NOT auto-applied. Applying this to a real database requires Board sign-off
-- (see CLAUDE.md hard constraint #5). To roll back: DROP SCHEMA signals CASCADE.

create schema if not exists signals;

create table if not exists signals.trade_signal (
    id            bigint generated always as identity primary key,
    created_at    timestamptz      not null default now(),
    symbol        text             not null,           -- Freqtrade futures notation, e.g. 'BTC/USDT:USDT'
    timeframe     text             not null,           -- decision cadence, e.g. '1d' (NOT the execution candle)
    side          text             not null check (side in ('long','short','flat')),
    conviction    double precision not null check (conviction >= 0 and conviction <= 1),
    rating        smallint         not null check (rating between 1 and 5),
    target_weight double precision          check (target_weight is null or (target_weight >= 0 and target_weight <= 1)),
    rationale     text,                                -- human-readable thesis (from the decision layer)
    model         text,                                -- decision model id, e.g. 'tradingagents:claude-opus-4-8'
    source_run_id text,                                -- TradingAgents / Paperclip run id, for audit
    valid_until   timestamptz      not null,           -- hard expiry; expired => no entry
    consumed_at   timestamptz,                         -- set by reader when acted upon (advisory)
    raw           jsonb                                -- full decision payload digest (reports, transcript refs)
);

-- Hot path: "latest non-expired signal for this symbol".
create index if not exists trade_signal_symbol_created_idx
    on signals.trade_signal (symbol, created_at desc);

create index if not exists trade_signal_valid_until_idx
    on signals.trade_signal (valid_until);

comment on table signals.trade_signal is
    'QTF decision-layer output. One row per decision. Read-only contract for Freqtrade. Dry-run desk.';
comment on column signals.trade_signal.side       is 'long | short | flat. flat or expired => no entry.';
comment on column signals.trade_signal.conviction is '0..1. Reader enters only above the configured conviction_threshold.';
comment on column signals.trade_signal.rating     is '1..5. Maps from TradingAgents 5-tier rating (Sell=1 .. Buy=5).';

-- Reader query (reference; implemented in the Freqtrade strategy):
--   select distinct on (symbol) symbol, side, conviction, rating, valid_until
--   from signals.trade_signal
--   where valid_until > now()
--   order by symbol, created_at desc;
