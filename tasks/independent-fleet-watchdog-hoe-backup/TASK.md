---
name: "Independent Fleet Watchdog (HoE backup)"
assignee: "head-of-engineering"
recurring: true
---

## Independent Fleet Watchdog (HoE backup)

Each time this routine fires, execute these steps:

### 1. Fetch fleet

GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/agents

Capture the full response. For each agent, record: id, name, status, lastHeartbeatAt, runtimeConfig. Call this the FLEET_SNAPSHOT.

### 2. Filter candidates

From FLEET_SNAPSHOT, keep only agents where:
- status is NOT "paused" AND status is NOT "idle"

### 3. For each candidate agent — check heartbeat runs (MANDATORY)

**Compute per-agent threshold (QUA-1417 — false-positive reduction):**

```
threshold_min = max(45, 2 × floor(runtimeConfig.heartbeat.intervalSec / 60))
```

If `runtimeConfig.heartbeat.intervalSec` is absent or null, default to `threshold_min = 45`.

Reference thresholds for current fleet:
- intervalSec=900 (15 min cadence): threshold = max(45, 30) = **45 min**
- intervalSec=1800 (30 min cadence): threshold = max(45, 60) = **60 min**
- intervalSec=3600 (1 hr cadence, e.g. HoR): threshold = max(45, 120) = **120 min**

For each candidate, fetch:
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/heartbeat-runs?agentId={agentId}&limit=3&order=desc

Classify the agent as ALIVE if ANY of these is true:
- The newest run has status "running" or "queued"
- The newest run with status "succeeded" has a finishedAt within the last `threshold_min` minutes (compare finishedAt to the Date response header from that same API call)

Classify the agent as STALE only if NONE of those conditions is met.

IMPORTANT: Do NOT compute time gaps by subtracting ISO timestamps yourself. Instead, compare only the finishedAt of the latest succeeded run against the Date header from the SAME HTTP response. Both are server-generated. Report the gap as: gap = (Date_header_epoch_ms - finishedAt_epoch_ms) / 60000. Round to 1 decimal.

If an agent is ALIVE, skip it entirely — do not reset, do not file.

### 4. For each STALE agent

Check if agent has active in_progress issues:
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?assigneeAgentId={agentId}&status=in_progress

- If active issues exist (count > 0): Reset agent to idle silently (PATCH /api/agents/{id} with {"status":"idle"}). Log suppression. Do NOT file P1.
- If no active issues: Reset agent to idle AND file a P1 issue (see step 5).

### 5. File P1 (only for STALE agents with no active issues)

Before filing, do a dedup check:
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=[P1+WATCHDOG]+<agent-name>&status=todo,in_progress,blocked,in_review

If match found: skip filing.

Otherwise file:
POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "priority": "critical",
  "title": "[P1 WATCHDOG] Agent <name> down — cascade risk",
  "description": "Agent: <id>\nName: <name>\nStatus: <status from FLEET_SNAPSHOT>\nLastHeartbeatAt: <lastHeartbeatAt from FLEET_SNAPSHOT>\nLatest run status: <status of newest run>\nLatest run finishedAt: <finishedAt of newest succeeded run>\nServer time (Date header): <Date header value>\nComputed gap: <gap> min (threshold: <threshold_min> min)\nDetected: <Date header value as ISO>",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "assigneeAgentId": "8f727b9b-9a3d-4d06-aa66-8cdad742f347"
}

### 6. Dispose this issue

PATCH this execution issue to status=done with a brief summary comment listing: agents scanned, agents flagged, agents classified ALIVE (with reason), agents classified STALE, P1s filed (if any), P1s skipped by dedup (if any).

Per QUA-1011/QUA-1017/QUA-1273/QUA-1417. Structurally independent from HoE error-state watchdog routines.
