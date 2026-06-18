# Quantum Trading Firm

![Org Chart](images/org-chart.png)

## What's Inside

> This is an [Agent Company](https://agentcompanies.io) package from [Paperclip](https://paperclip.ing)

| Content | Count |
|---------|-------|
| Agents | 7 |
| Skills | 37 |
| Tasks | 14 |

### Agents

| Agent | Role | Reports To |
|-------|------|------------|
| CEO | CEO | — |
| DevOps Bot | devops | head-of-engineering |
| Head of Engineering | CTO | ceo |
| Head of Research | researcher | ceo |
| Head of Risk | security | ceo |
| Quant Researcher | researcher | head-of-research |
| Risk Monitor | general | head-of-risk |

### Skills

All skills not referenced by an agent were pruned; the 37 below are the ones in use.

| Skill | Description | Source |
|-------|-------------|--------|
| anthropics/skills/claude-api | Build, debug, and optimize Claude API / Anthropic SDK apps. Apps built with this skill should include prompt caching. Also handles migrating existing Claude API code between Claude model versions (4.5 → 4.6, 4.6 → 4.7, retired-model replacements). TRIGGER when: code imports `anthropic`/`@anthropic-ai/sdk`; user asks for the Claude API, Anthropic SDK, or Managed Agents; user adds/modifies/tunes a Claude feature (caching, thinking, compaction, tool use, batch, files, citations, memory) or model (Opus/Sonnet/Haiku) in a file; questions about prompt caching / cache hit rate in an Anthropic SDK project. SKIP: file imports `openai`/other-provider SDK, filename like `*-openai.py`/`*-generic.py`, provider-neutral code, general programming/ML. | [github](https://github.com/anthropics/skills) |
| anthropics/skills/doc-coauthoring | Guide users through a structured workflow for co-authoring documentation. Use when user wants to write documentation, proposals, technical specs, decision docs, or similar structured content. This workflow helps users efficiently transfer context, refine content through iteration, and verify the doc works for readers. Trigger when user mentions writing docs, creating proposals, drafting specs, or similar documentation tasks. | [github](https://github.com/anthropics/skills) |
| anthropics/skills/docx | Use this skill whenever the user wants to create, read, edit, or manipulate Word documents (.docx files). Triggers include: any mention of 'Word doc', 'word document', '.docx', or requests to produce professional documents with formatting like tables of contents, headings, page numbers, or letterheads. Also use when extracting or reorganizing content from .docx files, inserting or replacing images in documents, performing find-and-replace in Word files, working with tracked changes or comments, or converting content into a polished Word document. If the user asks for a 'report', 'memo', 'letter', 'template', or similar deliverable as a Word or .docx file, use this skill. Do NOT use for PDFs, spreadsheets, Google Docs, or general coding tasks unrelated to document generation. | [github](https://github.com/anthropics/skills) |
| anthropics/skills/internal-comms | A set of resources to help me write all kinds of internal communications, using the formats that my company likes to use. Claude should use this skill whenever asked to write some sort of internal communications (status reports, leadership updates, 3P updates, company newsletters, FAQs, incident reports, project updates, etc.). | [github](https://github.com/anthropics/skills) |
| garrytan/gstack/autoplan |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/careful |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/document-release |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/freeze |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/gstack-openclaw-investigate | Use when asked to debug, fix a bug, investigate an error, or do root cause analysis, and when users report errors, stack traces, unexpected behavior, or say something stopped working. | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/guard |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/investigate |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/office-hours |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/plan-ceo-review |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/retro |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/review |  | [github](https://github.com/garrytan/gstack) |
| garrytan/gstack/unfreeze |  | [github](https://github.com/garrytan/gstack) |
| microsoft/skills/continual-learning | Guide for implementing continual learning in AI coding agents — hooks, memory scoping, reflection patterns. Use when setting up learning infrastructure for agents. | [github](https://github.com/microsoft/skills) |
| openai/skills/gh-address-comments | Help address review/issue comments on the open GitHub PR for the current branch using gh CLI; verify gh auth first and prompt the user to authenticate if not logged in. | [github](https://github.com/openai/skills) |
| openai/skills/gh-fix-ci | Use when a user asks to debug or fix failing GitHub PR checks that run in GitHub Actions; use `gh` to inspect checks and logs, summarize failure context, draft a fix plan, and implement only after explicit approval. Treat external providers (for example Buildkite) as out of scope and report only the details URL. | [github](https://github.com/openai/skills) |
| paperclipai/paperclip/diagnose-why-work-stopped |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/paperclip |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/paperclip-converting-plans-to-tasks |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/paperclip-create-agent |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/paperclip-create-plugin |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/paperclip-dev |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/para-memory-files |  | [github](https://github.com/paperclipai/paperclip) |
| paperclipai/paperclip/terminal-bench-loop |  | [github](https://github.com/paperclipai/paperclip) |
| qtf/skills/signal-adapter | QTF's decision-to-execution bridge. Read this before touching the signal-adapter: TradingAgents (daily spot-sentiment) -> Postgres signals.trade_signal -> Freqtrade Binance USDT-M futures DRY-RUN. Encodes the tech stack, the milestone gates, who owns the build (Head of Engineering builds it in-org; DevOps Bot is the only path to prod; NO new agent), and the hard rules (dry_run only; no exchange orders; Freqtrade owns risk; secrets via .env; promotion follows Research->Risk->Board). Use when building, reviewing, scheduling, or reasoning about the signal-adapter, write_signal(), the signals.trade_signal schema, or the signal-follower Freqtrade strategy. | first-party (local) |
| ruvnet/ruflo/adr-review | Review code changes against accepted ADRs for compliance violations | [github](https://github.com/ruvnet/ruflo) |
| ruvnet/ruflo/github-code-review | Comprehensive GitHub code review with AI-powered swarm coordination | [github](https://github.com/ruvnet/ruflo) |
| ruvnet/ruflo/pair-programming | AI-assisted pair programming with multiple modes (driver/navigator/switch), real-time verification, quality monitoring, and comprehensive testing. Supports TDD, debugging, refactoring, and learning sessions. Features automatic role switching, continuous code review, security scanning, and performance optimization with truth-score verification. | [github](https://github.com/ruvnet/ruflo) |
| trailofbits/skills/ask-questions-if-underspecified | Clarify requirements before implementing. Use when serious doubts arise. | [github](https://github.com/trailofbits/skills) |
| trailofbits/skills/audit-context-building | Enables ultra-granular, line-by-line code analysis to build deep architectural context before vulnerability or bug finding. | [github](https://github.com/trailofbits/skills) |
| trailofbits/skills/differential-review |  | [github](https://github.com/trailofbits/skills) |
| trailofbits/skills/insecure-defaults | Detects fail-open insecure defaults (hardcoded secrets, weak auth, permissive security) that allow apps to run insecurely in production. Use when auditing security, reviewing config management, or analyzing environment variable handling. | [github](https://github.com/trailofbits/skills) |
| trailofbits/skills/modern-python | Configures Python projects with modern tooling (uv, ruff, ty). Use when creating projects, writing standalone scripts, or migrating from pip/Poetry/mypy/black. | [github](https://github.com/trailofbits/skills) |
| trailofbits/skills/property-based-testing | Provides guidance for property-based testing across multiple languages and smart contracts. Use when writing tests, reviewing code with serialization/validation/parsing patterns, designing features, or when property-based testing would provide stronger coverage than example-based tests. | [github](https://github.com/trailofbits/skills) |

## Signal Adapter initiative

QTF is adding a **signal-adapter**: a decision→execution bridge that records a daily TradingAgents directional view (spot + news + sentiment, no futures awareness) into Postgres `signals.trade_signal`, which a Freqtrade strategy follows **dry-run** on Binance USDT-M perpetual futures. The package owns only the schema, the `write_signal()` writer, and the read-side strategy — not alpha, not risk, not order placement.

It is built **in-org with no new agent**: **Head of Engineering** owns the build and **DevOps Bot** remains the only path to prod (per `RECONCILIATION.md` — a dedicated engineer/runner agent would duplicate them and strain principle #7). A daily routine, `signal-adapter-daily-run` (06:00 UTC), wakes the fleet via the issue it generates and **ships PAUSED**; its real cost ceiling is TradingAgents' own metered API key, not any Paperclip budget.

Guardrails: `dry_run: true` only (going live is a Board decision); no exchange order calls; Freqtrade owns all risk knobs; secrets via `.env` only; the signal-follower strategy is promoted to the fleet only through Research → Risk → Board. See the `qtf/skills/signal-adapter` skill and `signal-adapter/BUILD_PLAN.md`.

> Note: the `qtf/skills/signal-adapter` skill is a first-party addition and is intentionally NOT counted in the generated Skills total above (621) — regenerate the catalog if you want it folded in.

## Getting Started

```bash
pnpm paperclipai company import this-github-url-or-folder
```

See [Paperclip](https://paperclip.ing) for more information.

---
Exported from [Paperclip](https://paperclip.ing) on 2026-06-18
