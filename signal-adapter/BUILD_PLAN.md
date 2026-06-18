# Signal Adapter — Build Plan

Dry-run only. Each milestone **pauses for Board review**. `[BOARD]` = a human decision is
needed before that code proceeds. Grounded in the 2026-06-18 upstream-tool review (see README).

## M1 — Contract (schema)  ← complete, paused here
- [x] `signals.trade_signal` DDL — `db/0001_signals_schema.sql`
- [ ] `[BOARD]` Before any DB apply: which Postgres instance, and is schema-per-domain
      (`signals` = ours) confirmed? (Constraint #5: pause before writing a real DB. I have
      no `DATABASE_URL` and will not apply the migration unprompted.)

## M2 — Writer (decision → row)  [blocked on M1 decisions]
- `writer/write_signal.py` — validate a decision against the schema, insert one row.
- `writer/tradingagents_run.py` — `propagate(coin, date, asset_type="crypto")` → map the
  5-tier rating → `side` / `conviction` / `rating` → `write_signal(...)`.
- `[BOARD]` Confirm the rating→signal mapping (proposed default below).
- `[BOARD]` Symbol universe (proposed: **BTC, ETH only** to start; `BTC-USD`→`BTC/USDT:USDT`).
- `[BOARD]` `valid_until` horizon (proposed: **26h** from a daily run, so one missed/late run
      still leaves a fresh signal but a 2-day gap parks the desk).
- `[BOARD]` TradingAgents LLM provider + key (Anthropic vs OpenAI; use a **metered** key if
      you want a hard dollar budget on the routine).

## M3 — Reader (Freqtrade strategy)  [blocked]
- `strategy/external_signal_strategy.py` — `bot_loop_start()` reads latest non-expired row
  per pair (one query, cached); `populate_entry_trend` sets `enter_long`/`enter_short` by
  `side` above `conviction_threshold`; `flat`/expired ⇒ no entry; `populate_exit_trend`
  exits when the signal no longer supports the side.
- `strategy/config.futures.dryrun.json` — `trading_mode=futures`, `margin_mode=isolated`,
  `dry_run=true`, `dry_run_wallet`, `BTC/USDT:USDT`, `can_short`, `leverage()→1.0`.
- `[BOARD]` `conviction_threshold` — start **conservative** (proposed **0.6**: fewer, higher-quality entries during validation).
- `[BOARD]` `max_open_trades`, `dry_run_wallet`, leverage policy (proposed **1x**).

## M4 — Orchestration (Paperclip) + promotion  [blocked; governance-gated]
- `[BOARD]` Engineer-agent hire (board-approval gated by design).
- Daily routine: a `process`- or LLM-adapter agent runs TradingAgents → `write_signal`.
  `catchUpPolicy: skip_missed` (don't backfill); hard budget on the assigned agent.
  (Verify the `process` adapter is enabled on this Paperclip build — docs say it may be
  "not yet implemented in V1".)
- `[BOARD]` Run the routine on **metered API credits** (hard ceiling) vs a Max subscription
  (quota-bound, dollar budget won't trip).
- This is a **strategy promotion** → QTF's Research → Risk → Board gate applies before it
  touches the fleet.

## Proposed default rating → signal map (confirm in M2)
| TradingAgents rating | `rating` | `side` | `conviction` |
|---|---|---|---|
| Sell | 1 | short | 1.0 |
| Underweight | 2 | short | 0.5 |
| Hold | 3 | flat | 0.0 |
| Overweight | 4 | long | 0.5 |
| Buy | 5 | long | 1.0 |

> Note: with `conviction_threshold = 0.6`, only `Buy`/`Sell` (conviction 1.0) would open a
> position; `Overweight`/`Underweight` (0.5) would not. That's intentional for the
> validation phase — confirm or adjust the threshold/mapping together.
