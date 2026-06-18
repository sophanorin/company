# QTF Signal Adapter

Decision → execution bridge for **Quantum Trading Firm**. Dry-run only, Binance USDT-M
perpetual futures. This repo is the contract between the LLM decision layer and Freqtrade.

```
OpenBB            data: crypto spot OHLCV + news        [external, not ours]
  │
TradingAgents     decision: daily 5-tier rating/coin    [external, not ours]
  │   (runs on Claude/OpenAI; spot+news+sentiment only — no Binance/futures awareness)
  ▼
signal-adapter    THIS REPO: write decision → signals.trade_signal; read contract
  │
Freqtrade         execution: futures dry-run; owns sizing/stops/leverage/ROI  [follows the signal]
  │
Paperclip         orchestration: daily routine + governance  (agents.rn4i.com)
```

**The reframe:** "trading agents on Binance futures" = TradingAgents produces a *daily
directional view per coin from spot + news + sentiment*; this adapter records it; a
Freqtrade *futures dry-run* strategy follows it and owns all futures mechanics.
TradingAgents is **not** a Binance-futures signal generator and does not become one.

## What the upstream-tool review established (2026-06-18)
- **TradingAgents** — LangGraph multi-agent. Run: `_, decision =
  TradingAgentsGraph(...).propagate("BTC-USD", "YYYY-MM-DD", asset_type="crypto")`.
  Output: a 5-tier string `Sell|Underweight|Hold|Overweight|Buy` (deterministically
  parsed). Crypto mode (PR #567) is **analysis-only on daily SPOT data (yfinance
  `BTC-USD`)** — no Binance, futures, funding, or execution. Daily cadence, dollars/run,
  needs an LLM key.
- **OpenBB** — supplies crypto **spot OHLCV (yfinance, no key) + general news**, enough to
  feed TradingAgents. Does **not** cover Binance perps / funding / open-interest (only
  Deribit dated futures). Futures context, if needed, comes from Binance *public* REST —
  read-only, never orders.
- **Freqtrade** — consumes the external signal via the idiomatic DIY pattern: read
  `signals.trade_signal` in `bot_loop_start()`, cache, apply in
  `populate_entry_trend/exit_trend`. (`external_message_consumer` is Freqtrade↔Freqtrade
  only — not usable here.) Futures dry-run: `trading_mode=futures`, `margin_mode=isolated`,
  pairs `BTC/USDT:USDT`, `can_short=True`, `leverage()→1.0`. Freqtrade owns every risk knob.
- **Paperclip** — daily routine (`catchUpPolicy: skip_missed`,
  `concurrencyPolicy: skip_if_active`) wakes an agent that runs TradingAgents →
  `write_signal()`. Adding the engineer agent is **board-approval gated**. Dollar budgets
  only bite on metered API credits, not Max subscriptions.

## Layout
| Path | Purpose | Status |
|------|---------|--------|
| `db/0001_signals_schema.sql` | the contract (`signals.trade_signal`) | **done** |
| `writer/` | `write_signal()` + TradingAgents rating→signal mapping | not built (gated on M2 decisions) |
| `strategy/` | Freqtrade signal-follower strategy + futures dry-run config | not built (M3) |
| `.env.example` | required env (no secrets) | done |

## Status
**Milestone 1 (schema) complete; paused for review.** See `BUILD_PLAN.md` for the next
milestones and the decisions needed before code proceeds. Guardrails: `CLAUDE.md`.
