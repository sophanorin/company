# Handoff ↔ QTF Reconciliation

**Date:** 2026-06-18 · **From:** Engineering/ops (Claude Code, local builder) · **To:** Board (Rn) · **Status:** resolved (Board accepted 2026-06-20)

> **Board decision 2026-06-20 ([TRA-9](/TRA/issues/TRA-9), [TRA-13](/TRA/issues/TRA-13)):** The proposed "Execution Adapter Engineer" hire was rejected. The signal-adapter is owned in-org: Head of Engineering builds the adapter; DevOps Bot is the only path to prod, after Head of Engineering reviews the diff. No new agent is hired for this work.

## TL;DR

The "TradingAgents → Freqtrade" handoff and the live Quantum Trading Firm share the
**same safety and governance DNA** (dry-run floor, Freqtrade owns risk, gated promotion,
no exchange calls) but propose **different sources of alpha**. The handoff's whole
decision layer — OpenBB, TradingAgents, the `signals.trade_signal` schema, the
"execution adapter," and a proposed "Execution Adapter Engineer" hire (hire **rejected by Board 2026-06-20 — see [TRA-9](/TRA/issues/TRA-9)**) — has **zero footprint**
in the company package on disk. The live firm generates alpha **in-house** (Head of
Research specs hypotheses → Quant backtests → Risk gates → DevOps deploys Freqtrade
strategies that carry their own entry logic).

Building the handoff as written (a standalone adapter + a cron "routine agent" that
writes signals Freqtrade acts on) would **bolt a second, unvetted decision layer onto a
running firm and bypass its own Research → Risk → Board promotion gate.** Recommendation:
if TradingAgents is still wanted, introduce it **as a research hypothesis inside the
existing org**, not as parallel infrastructure. Three decisions for you at the bottom.

## The two designs

| Dimension | Live QTF (on disk) | Handoff doc |
|---|---|---|
| Source of alpha | In-house researched Freqtrade strategies (indicator/regime logic) | External TradingAgents LLM debate (Claude API) |
| Who decides | Head of Research picks hypotheses; Quant backtests; promotion gated | TradingAgents emits one signal per symbol per run |
| Freqtrade's job | Runs the strategy's own entry/exit; owns sizing/stops/ROI | Reads `signals.trade_signal`; enters by `side` above `conviction_threshold` |
| Signal path | Internal to each strategy; nothing external ingested | OpenBB → TradingAgents → Postgres `signals` → adapter → Freqtrade |
| Desk / cadence | `freqtrade-swing-dryrun.service` (swing) | `scalp.rn4i.com` (scalp); daily TradingAgents run |
| What "adapter" means | Fleet monitor/aggregator on `127.0.0.1:9100` (P&L, health) — Head of Eng's G3 uptime KPI | Signal translator (DB row → Freqtrade input) — net-new |
| Engineering owner | Head of Engineering + DevOps Bot (DevOps = only path to prod) | Owned in-org. Head of Engineering builds the adapter; DevOps Bot is the only path to prod, after Head of Engineering reviews the diff. No new agent is hired for this work. _(Execution Adapter Engineer hire rejected by Board 2026-06-20 — see [TRA-9](/TRA/issues/TRA-9))_ |
| Governance | Research → Risk → Board promotion gate, enforced | Unspecified; routine would write signals directly |

## Where they agree (keep as-is)

- **Dry-run is the floor**; live capital is a separate Board decision. Identical.
- **Freqtrade owns sizing, stoploss, ROI, max_open_trades.** Identical; Risk Monitor enforces.
- **No direct exchange calls, no withdrawal-permission keys, secrets via `.env` only.** Consistent with QTF safety rules.
- **"Pause and ask before destructive / deploy / risk-config changes."** This is exactly QTF's approval-gate + DevOps-only-path + Board-gated-service-edit model.
- **"Decisions are data; execution is Freqtrade's job."** Compatible — Freqtrade stays the executor either way.

## Where they conflict (resolve before building)

1. **Source of alpha / "the brain."** TradingAgents-as-brain vs. Head-of-Research-owns-the-pipeline. A live LLM signal source can't be walk-forward validated the way the firm's principle #4 ("Backtests lie. Walk-forward is required before any promotion") demands. You'd validate it by **shadow/paper-trading**, not backtest.
2. **"Adapter" name collision.** The live `:9100` adapter is a *monitoring* service whose uptime is Head of Eng's headline KPI. The handoff's "execution adapter" is a *signal translator*. Same word, unrelated components — rename one before either is discussed in tickets.
3. **scalp vs swing.** Handoff targets `scalp.rn4i.com` (intraday). Live desk is `swing-dryrun` (multi-day). TradingAgents' daily cadence fits swing, not scalp. Is this a second desk, or naming drift?
4. **New hire vs existing staff — resolved.** The handoff's "Execution Adapter Engineer (this is you)" hire was **rejected by Board 2026-06-20 (see [TRA-9](/TRA/issues/TRA-9))**: it duplicated Head of Engineering + DevOps Bot, and a new agent editing fleet infra would strain principle #7 ("DevOps Bot is the only path from research to production"). Owned in-org: Head of Engineering builds the adapter; DevOps Bot is the only path to prod, after Head of Engineering reviews the diff. No new agent is hired for this work.
5. **Promotion gate.** A signal-follower strategy is *still a strategy*. Deploying it = "strategy promotion → fleet" + "new trader added to fleet," both **Board-approved** in the decision matrix. The handoff's "routine writes signals, Freqtrade acts" quietly skips Research → Risk → Board.
6. **Budget ceiling.** The handoff already flags this: `claude_local`/Max-subscription adapters show **$0 spend**, so a dollar budget won't trip. Every live QTF agent is `claude_local`. For a true hard cap on a TradingAgents routine, run it on **metered API credits**. (The firm has clearly felt runaway-loop pain already — note the graveyard of cascade-detection / auto-retry watchdog routines.)

## Genuinely new vs. duplicative

- **New (no equivalent exists):** OpenBB data layer · TradingAgents signal source · `signals.trade_signal` Postgres schema · a conviction-threshold signal-follower Freqtrade strategy.
- **Duplicative / colliding:** "engineer agent" (Head of Eng + DevOps already cover it) · "cron routine with hard budget + skip catch-up" (the firm already runs cron routines with `skip_if_active` + per-agent budgets) · "adapter" (name already taken by `:9100`).

## Recommended path — the clean merge

Don't fork the firm. Route TradingAgents through the org it already has:

1. **Head of Research** specs an "LLM-debate signal" hypothesis (symbol set, expected edge, regime).
2. **Quant Researcher** shadow-runs TradingAgents output against a swing baseline over a window and measures realized hit-rate / edge (shadow-trade, since you can't walk-forward a live LLM).
3. If it clears, **Head of Risk** gates it — `conviction_threshold` becomes a *risk parameter* — and **Board** approves the promotion + new trader.
4. **Head of Eng / DevOps Bot** then build the `signals` schema + execution adapter as fleet infrastructure and deploy a signal-follower strategy that reads it. No new agent required.

This keeps every existing gate intact and answers the handoff's "open decisions"
(`conviction_threshold`, cadence, API-vs-Max) through the firm's own process instead of
pre-deciding them in isolation.

## Caveat on visibility

This analysis is of the **deployable package on your Mac**, not the running VPS
(`vmi3234291`, `/opt/qtf`, or the Postgres DB). The "zero footprint" claims are about
this package. If a `signals` schema or signal adapter already exists on the VPS, that
changes the picture and I can't see it from here — flag it and I'll fold it in.

## Decisions for the Board

1. **Is TradingAgents still the intended decision layer, a candidate to evaluate, or dropped?** (This gates everything else.)
2. **scalp vs swing** — one desk renamed, or two separate desks?
3. **If we proceed:** route via the research-hypothesis path above (recommended), or stand it up as standalone infra you'll govern separately?

*Deferred until #1 is "yes":* `conviction_threshold` value, routine cadence, and whether the routine runs on API credits (hard ceiling) or a Max subscription (quota-bound).
