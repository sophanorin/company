---
name: "Fleet Watchdog — Cascade Detection"
assignee: "devops-bot"
recurring: true
---

## Fleet Watchdog Runbook

**Change 1 deployed (QUA-1159, QUA-818 plan f964a52b):**
As the FIRST action after checkout — before any other step — call the scan-on-checkout script:

### Step 0 — Scan-on-Checkout (REQUIRED FIRST)

```bash
PAPERCLIP_API_URL=http://127.0.0.1:3100 \
  PAPERCLIP_COMPANY_ID=422db5c8-5cae-407e-a465-d26421f2b0b0 \
  bash /opt/qtf/eng/head/health/fleet-watchdog-scan-on-checkout.sh "$THIS_EXECUTION_ISSUE_ID"
```

This posts a structured fleet scan comment within seconds of checkout, satisfying QUA-818 AC-1 (scan within 2 min of cron fire). Do not process any backlog before this step.

---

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

For each flagged agent, perform the deduplication check (Step 3.5) before filing a P1 issue.

### 3.5. Deduplication check

Before filing a P1 for each flagged agent, search for existing open P1 alert issues:

GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=[P1+WATCHDOG]+<agent-name>&status=todo,in_progress,blocked,in_review

- If a matching open issue is found: skip — log silently and continue to the next flagged agent.
- If no matching open issue is found: file the P1 using the payload below.

POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "priority": "critical",
  "title": "[P1 WATCHDOG] Agent <name> down — cascade risk",
  "description": "Agent: <id>\nName: <name>\nStatus: <status>\nLastHeartbeatAt: <ts>\nGap: <N> min (threshold: <threshold_min> min)\nDetected: <ISO timestamp>",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "assigneeAgentId": "4d817df7-5ac7-4be2-bae0-81dcaa385213"
}

### 4. If no agents flagged

No action — silent heartbeat. Do NOT file issues for paused or idle agents.

---

### 5. Error-event log check (transient error detection — QUA-837)

**Purpose:** Catch errors that were cleared before this watchdog scan (transient errors invisible to Steps 1–4).

**Source:** QUA-51 comment thread (issue `5096b50b-4d74-47c1-9d48-0bc3d38df8bd`) — the audit log written by the Error-State Auto-Retry Heartbeat ([QUA-836](/QUA/issues/QUA-836)).

**Budget:** One comment-list read per scan cycle (negligible).

#### 5.1 — Read recent error-event log entries

```
GET /api/issues/5096b50b-4d74-47c1-9d48-0bc3d38df8bd/comments?order=desc
```

From the returned comments, collect all entries where:
- The comment body is a JSON object with `"event": "p1_new_error_detected"`
- `createdAt` is within the last 30 minutes (NOW − 30 min ≤ createdAt ≤ NOW)

For each such entry, extract: `agentId`, `agentName`, `errorDetectedAt`.

If no such entries exist in the 30-min window: skip to Step 6.

#### 5.2 — Dedup against existing P1 alerts

For each log entry collected in Step 5.1:

```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=[P1+WATCHDOG]+<agentName>&status=todo,in_progress,blocked,in_review
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=[P1+WATCHDOG+LOG]+<agentId>&status=todo,in_progress,blocked,in_review
```

- If **any** matching open P1 issue is found (either from Steps 3.5 or a prior watchdog-log scan): **skip** — duplicate already exists.
- If **no** matching open P1 issue is found: proceed to Step 5.3.

#### 5.3 — File watchdog log-based P1 alert

```
POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "priority": "critical",
  "title": "[P1 WATCHDOG LOG] Agent <agentName> — transient error detected",
  "description": "**Transient error detected via error-event log (QUA-837 belt-and-suspenders check).**\n\nThe agent entered error state but had already recovered by the time the watchdog scan ran — so it was invisible to the live-state check (Steps 1–4).\n\n**Source log entry:**\n- Event: `p1_new_error_detected`\n- Agent: <agentName> (`<agentId>`)\n- Error detected at: <errorDetectedAt>\n- Log comment on: [QUA-51](/QUA/issues/5096b50b-4d74-47c1-9d48-0bc3d38df8bd)\n\n**Why this alert exists:** QUA-836 may have already filed a P1 for this event. This watchdog alert is filed only when no prior P1 was found — ensuring auditors and the weekly reliability report reflect all error events, not just sustained ones. See [QUA-837](/QUA/issues/QUA-837).",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "assigneeAgentId": "4d817df7-5ac7-4be2-bae0-81dcaa385213"
}
```

### 6. Done

Mark the execution issue done with a summary comment:
```
Watchdog scan complete. Live-flagged: <N>. P1s filed (live): <N>. Log-window entries checked: <N>. Log-based P1s filed: <N>. Skipped (duplicate): <N>.
```
