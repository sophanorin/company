---
name: "[G3 Watchdog] DevOps Bot fleet health check"
assignee: "devops-bot"
recurring: true
---

Independent watchdog. Every 20 min: fetch full agent list, flag agents in error state or with heartbeat gap > max(30, 2×intervalSec_min) per agent (excluding paused/idle), file P1 alert issue if any detected.
