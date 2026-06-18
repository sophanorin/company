---
name: "signal-adapter"
description: "QTF's decision-to-execution bridge. Read this before touching the signal-adapter: TradingAgents (daily spot-sentiment) -> Postgres signals.trade_signal -> Freqtrade Binance USDT-M futures DRY-RUN. Encodes the tech stack, the milestone gates, who owns the build (Head of Engineering builds it in-org; DevOps Bot is the only path to prod; NO new agent), and the hard rules (dry_run only; no exchange orders; Freqtrade owns risk; secrets via .env; promotion follows Research->Risk->Board). Use when building, reviewing, scheduling, or reasoning about the signal-adapter, write_signal(), the signals.trade_signal schema, or the signal-follower Freqtrade strategy."
slug: "signal-adapter"
metadata:
  sources:
    -
      kind: "local-dir"
      path: "signal-adapter"
key: "qtf/skills/signal-adapter"
---

# QTF Signal Adapter

The signal-adapter is QTF's **decision → execution bridge, and nothing more.**
TradingAgents (the decision layer) writes one row per decision into Postgres
`signals.trade_signal`; a Freqtrade strategy (the execution layer) reads the
latest non-expired row per pair and trades it **dry-run** on Binance USDT-M
perpetual futures. This package owns ONLY three things: the schema, the writer
(`write_signal`), and the read-side Freqtrade strategy.

**Golden rule:** decisions are data; execution is Freqtrade's job. No alpha
logic and no exchange order calls live in this package.

## Who owns the build (load-bearing governance)

Per `RECONCILIATION.md`, the adapter is built **in-org — NO new agent.**
**Head of Engineering** owns the build as fleet infrastructure; **DevOps Bot**
is the only path to prod; **Head of Research** specs the TradingAgents signal as
a research hypothesis; the **Quant Researcher** shadow/paper-trades it; **Head of
Risk** gates it; the **Board** approves. A standalone "execution-adapter-engineer"
or "signal-runner" agent is explicitly **out of scope** (duplicative of Head of
Eng + DevOps Bot; strains principle #7). The daily TradingAgents run is driven by
the `signal-adapter-daily-run` routine, which wakes the fleet via the issue it
generates — exactly like every other routine — and Head of Engineering owns the
resulting work.

## Read these first (authoritative spec)

- `signal-adapter/CLAUDE.md` — the contract and golden rule.
- `signal-adapter/BUILD_PLAN.md` — milestones M1–M4, `[BOARD]` gates, proposed defaults.
- `signal-adapter/README.md` — overview and layout.
- `RECONCILIATION.md` — why this is routed through the existing org (Head of Research specs it, Quant shadow/paper-trades it, Head of Risk gates it, Board approves, Head of Eng / DevOps Bot build it) instead of bolting on a second, unvetted decision layer. No standalone alpha source; no new agent.

## The reframe (load-bearing)

**TradingAgents is daily spot-sentiment, not a futures signal.** "Trading agents
on Binance futures" means TradingAgents produces a *daily directional view per
coin from spot + news + sentiment*; the adapter merely records it; a Freqtrade
*futures dry-run* strategy follows it and owns all futures mechanics.
TradingAgents runs analysis-only on daily SPOT data (yfinance `BTC-USD`, crypto
mode), has **no** Binance/futures/funding/OI/execution awareness, and never
becomes a futures signal generator. It runs daily, costs dollars per run, and
needs an LLM key.

## Tech stack (who owns what)

| Layer | Tool | Owns | Ours? |
|---|---|---|---|
| Data | OpenBB | crypto spot OHLCV + general news | external |
| Decision | TradingAgents (LangGraph multi-agent) | daily 5-tier rating/coin | external |
| **Bridge** | **signal-adapter** | schema + `write_signal` + read-side strategy | **THIS PACKAGE (built in-org by Head of Eng)** |
| Execution | Freqtrade | futures dry-run; ALL sizing/stops/leverage/ROI/max_open_trades | follows the signal |
| Orchestration | Paperclip (`agents.rn4i.com`) | daily routine + governance | external |

The one interface is `signals.trade_signal` (`db/0001_signals_schema.sql`):
`side ∈ {long, short, flat}`; `flat` or expired (`valid_until < now`) ⇒ no entry.
Freqtrade ingests via the DIY pattern — `bot_loop_start()` reads + caches the
table, applied in `populate_entry/exit_trend`. `external_message_consumer` is
Freqtrade↔Freqtrade only and is NOT usable here.

## Milestones & gates (pause for Board review at each [BOARD])

- **M1 — Contract (schema):** `db/0001_signals_schema.sql`. `[BOARD]` before any DB apply: which Postgres instance + confirm schema-per-domain. No migration applied unprompted (no `DATABASE_URL`).
- **M2 — Writer:** `writer/write_signal.py` + `writer/tradingagents_run.py`. `[BOARD]`: rating→signal map, symbol universe (proposed BTC+ETH; `BTC-USD`→`BTC/USDT:USDT`), `valid_until` horizon (proposed 26h), LLM provider + metered key.
- **M3 — Reader (Freqtrade strategy):** `strategy/external_signal_strategy.py` + `strategy/config.futures.dryrun.json` (`trading_mode=futures`, `margin_mode=isolated`, `dry_run=true`, `BTC/USDT:USDT`, `can_short`, `leverage()→1.0`). `[BOARD]`: `conviction_threshold` (proposed 0.6), `max_open_trades`, `dry_run_wallet`, leverage policy (proposed 1x).
- **M4 — Orchestration + promotion:** the daily routine wakes the fleet → Head of Engineering runs `write_signal` for the symbol set. `[BOARD]`: metered credits vs Max subscription for TradingAgents' key. Strategy promotion to the fleet follows Research → Risk → Board, applied by DevOps Bot. No new agent is hired for any of this.

**Proposed rating→signal map (confirm in M2):** Sell=1/short/1.0 · Underweight=2/short/0.5 · Hold=3/flat/0.0 · Overweight=4/long/0.5 · Buy=5/long/1.0. With `conviction_threshold=0.6`, only Buy/Sell (1.0) open positions — intentional for validation.

## Hard constraints (never violate)

1. `dry_run: true` in every Freqtrade config. Going live is a Board decision.
2. No direct exchange order calls (no ccxt orders, no automated `/forceentry`/`/forceexit`). Reading PUBLIC market data is fine.
3. No Binance keys with withdrawal permission; no committed secrets — `.env` (gitignored) + `.env.example`.
4. Freqtrade owns stoploss/ROI/stake/leverage/max_open_trades; the signal sets only `side` + `conviction`.
5. Pause and ask the Board before: applying a migration to a real DB, changing Freqtrade risk config, deploying, or installing system packages.
6. No new agent and no second decision layer. The adapter is plumbing built in-org; promotion to the fleet follows Research → Risk → Board.

## Orchestration & cost

- The daily `signal-adapter-daily-run` routine (06:00 UTC) uses `skip_if_active` + the default `skip_missed`: **missed runs are SKIPPED, never caught up.** The routine **ships PAUSED** and stays paused until M2 (the writer) has shipped and the Board has set the symbol universe, rating map, `valid_until` horizon, and LLM provider/key.
- **Stale-issue footgun (repo issue #4369):** `skip_if_active` + `skip_missed` can deadlock permanently if a stale todo issue lingers. Whoever picks up the routine-generated issue must close/expire it each run; `valid_until` expiry parks the desk so no backlog accrues.
- **Cost ceiling:** the REAL spend cap is TradingAgents' OWN metered API key, not any Paperclip budget — a Max-style budget reads ~$0 and will not trip. Control cost at the TradingAgents key.
