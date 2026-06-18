---
name: "Signal Adapter Daily Run"
assignee: "head-of-engineering"
recurring: true
---

Daily 06:00 UTC: run TradingAgents to produce a directional view (spot + news + sentiment) and record it into Postgres `signals.trade_signal` via `write_signal()`. A Freqtrade signal-follower strategy reads the row and trades it **dry-run only** on Binance USDT-M perpetual futures.

Ownership and gates (per `RECONCILIATION.md`, conflict #4 + recommended path — no new agent):
- Built in-org: **Head of Engineering** owns the build; **DevOps Bot** remains the only path to prod. No dedicated signal-runner/execution-adapter agent (would duplicate them and strain principle #7).
- `dry_run: true` only — going live is a Board decision. No direct exchange order calls. Freqtrade owns all risk knobs (sizing, stoploss, ROI, max_open_trades). Secrets via `.env` only.
- The signal-follower strategy reaches the fleet only through Research → Risk → Board promotion.
- Cost ceiling is TradingAgents' own metered API key, not a Paperclip budget.

Run cadence and self-expiry:
- `skip_if_active` + the default `skip_missed`: **missed runs are SKIPPED, never caught up** — the desk never replays a backlog of stale days.
- Each signal self-expires via `valid_until`: a row with `valid_until < now` (or `side = flat`) means **no entry**, so nothing lingers. Whoever picks up the routine-generated issue must close/expire it each run to avoid the stale-issue deadlock (repo issue #4369).

**Ships PAUSED until M2.** While paused this routine does not wake the fleet. See `signal-adapter/BUILD_PLAN.md` and the `qtf/skills/signal-adapter` skill.
