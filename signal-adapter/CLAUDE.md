# CLAUDE.md — Signal Adapter

Binding guardrails for any human or agent working in this directory. If a request
conflicts with this file, **stop and escalate to the Board (Rn)** rather than comply.

## What this is
The signal-adapter is QTF's **decision → execution bridge**. TradingAgents (decision
layer) writes one row per decision into the Postgres `signals.trade_signal` table; a
Freqtrade strategy (execution layer) reads the latest non-expired row per pair and
trades it **dry-run** on Binance USDT-M futures. This repo owns ONLY that contract:
the schema, the writer (`write_signal`), and the read-side Freqtrade strategy.

> Renamed from the handoff's "execution adapter" to avoid collision with QTF's existing
> fleet-monitoring adapter on `127.0.0.1:9100`. See `../RECONCILIATION.md`.

## Golden rule
**Decisions are data; execution is Freqtrade's job.** No alpha logic and no exchange
**order** calls live in this repo. It is a data handoff, nothing more.

## Hard constraints (never violate)
1. `dry_run: true` in every Freqtrade config. Going live is a deliberate Board decision.
2. **No direct exchange order calls.** No ccxt order placement. No automated `/forceentry`
   or `/forceexit`. Reading PUBLIC market data (OpenBB / Binance public REST) is the data
   layer's job and is fine — order placement is never ours.
3. **No Binance keys with withdrawal permission.** No secrets committed — use `.env`
   (gitignored) + `.env.example`.
4. **Freqtrade owns stoploss, ROI, stake, leverage, and max_open_trades.** The signal sets
   only direction (`long`/`short`/`flat`) and `conviction`. Never bypass these in the strategy.
5. **Pause and ask the Board before:** applying a migration to a real database, changing
   Freqtrade risk config, deploying anything, or installing system packages.

## The contract
`signals.trade_signal` (`db/0001_signals_schema.sql`) is the ONLY interface between layers.
`side ∈ {long, short, flat}`; `flat` or expired (`valid_until < now`) ⇒ no entry. The reader
treats the schema as read-only truth and never writes alpha back into it.

## Governance
This bridge introduces a new signal source into a running, gated firm. Deploying it to the
fleet is a **strategy promotion** and follows QTF's Research → Risk → Board gate; the
engineer-agent hire is **board-approval gated**. Do not wire it into production without
those approvals. See `../RECONCILIATION.md` and `BUILD_PLAN.md`.

## Build order
Schema → writer (`write_signal`) → Freqtrade strategy → orchestration. **Pause after each
milestone for review.** Current state: schema done; writer + strategy NOT yet built.
