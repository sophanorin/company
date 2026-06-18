---
name: "Fleet Watchdog — Cascade Detection"
assignee: "devops-bot"
recurring: true
---

## Fleet Watchdog Runbook

Each time this routine fires, execute the following steps:

### 1. Fetch fleet

GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/agents

### 2. Flag conditions

For each agent, check BOTH:
- condition A: status === "error"
- condition B: lastHeartbeatAt gap > threshold_min AND status !== "paused" AND status !== "idle"
  where threshold_min = max(30, 2 × (agent.runtimeConfig?.heartbeat?.intervalSec ?? 0) / 60)

NOTE: threshold_min is computed per-agent using the formula max(30, 2×intervalSec_min).
If runtimeConfig.heartbeat.intervalSec is absent or 0, threshold_min = 30. This ensures
1hr-cadence agents (e.g. HoR at 3600s) require a 120-min gap before triggering a P1 alert,
absorbing single-interval jitter. See QUA-1417 runbook.

### 3. If ANY agent is flagged

File one issue per flagged agent:

POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "priority": "critical",
  "title": "[P1 WATCHDOG] Agent <name> down — cascade risk",
  "description": "Agent: <id>\nName: <name>\nStatus: <status>\nLastHeartbeatAt: <ts>\nGap: <N> min\nDetected: <ISO timestamp>",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "assigneeAgentId": "4d817df7-5ac7-4be2-bae0-81dcaa385213"
}

### 4. If no agents flagged

No action — silent heartbeat. Do NOT file issues for paused or idle agents.
