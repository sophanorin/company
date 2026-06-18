---
name: "Error-State Auto-Retry Heartbeat"
assignee: "head-of-engineering"
recurring: true
---

## Error-State Auto-Retry Heartbeat

**Purpose:** Fix 2 of [QUA-40](/QUA/issues/QUA-40). Auto-schedules a single retry heartbeat 15 minutes after a wake-on-demand agent (intervalSec: null or 0) enters error state. Runs every 5 minutes.

**State tracker:** [QUA-51](/QUA/issues/QUA-51) — document key `retry-state`, audit events posted as comments there.

---

## Execution procedure

When this routine fires and creates a new execution issue, checkout and follow these exact steps:

### Step 1 — Load state
```
GET /api/issues/5096b50b-4d74-47c1-9d48-0bc3d38df8bd/documents/retry-state
```
Parse the JSON from the markdown code block body. Record `baseRevisionId` from the response.
If 404: initialize `{"retryEntries":[],"p1AlertedAgentIds":[],"lastRunAt":null,"staleCleanupLastRunAt":null,"schema":"v2"}`.
If existing state is missing `p1AlertedAgentIds` (v1 schema), add `"p1AlertedAgentIds": []` before processing.

### Step 2 — Scan agents
```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/agents
```
Build two sets:
- `currentlyErrored` = agents where `status === "error"` AND `(intervalSec === null || intervalSec === 0)`
- `currentlyErroredIds` = set of their agentIds

### Step 3 — Idempotency: handle agents that recovered before retry

For each entry in `state.retryEntries` where `agentId NOT IN currentlyErroredIds`:
- **If `retryFiredAt === null` (recovered before retry fired):**
  - Set `retryOutcome: "recovered_before_retry"`, `resolvedAt: NOW`
  - **P1 recovery alert:** If `agentId IN state.p1AlertedAgentIds`:
    - Post comment on QUA-51: `{"event":"p1_error_resolved","agentId":"...","agentName":"...","resolvedAt":"<NOW>","note":"Agent cleared error state before T+15 retry window — P1 alert auto-resolved."}`
    - Remove agentId from `state.p1AlertedAgentIds`
  - Post audit comment on QUA-51: `{"event":"agent_recovered_before_retry","agentId":"...","agentName":"...","errorDetectedAt":"...","resolvedAt":"<NOW>","note":"Agent cleared error state before T+15 retry window"}`
  - Remove entry from state.retryEntries
- **If `retryFiredAt !== null` AND `retryOutcome === "pending"`:**
  - Agent recovered after retry fired — this is a success
  - Set `retryOutcome: "success"`, `resolvedAt: NOW`
  - **P1 recovery alert:** If `agentId IN state.p1AlertedAgentIds`:
    - Post comment on QUA-51: `{"event":"p1_error_resolved","agentId":"...","agentName":"...","resolvedAt":"<NOW>","note":"Agent recovered after T+15 retry — P1 alert auto-resolved."}`
    - Remove agentId from `state.p1AlertedAgentIds`
  - Post audit comment on QUA-51: `{"event":"auto_retry_success","agentId":"...","agentName":"...","retryFiredAt":"...","resolvedAt":"<NOW>"}`
  - Remove entry from state.retryEntries
- **If `retryOutcome` is already set (success/error/recovered_before_retry):** remove stale entry

### Step 4 — Process currently-errored agents

**For each agent in `currentlyErrored`:**

**a. Not in state.retryEntries** (new error detected):
   - **Immediate P1 alert (QUA-836):** If `agentId NOT IN state.p1AlertedAgentIds`:
     - Post comment on QUA-51:
       ```json
       {
         "event": "p1_new_error_detected",
         "priority": "P1",
         "agentId": "<agentId>",
         "agentName": "<agentName>",
         "errorDetectedAt": "<NOW>",
         "note": "New agent error detected by auto-retry heartbeat. T+15 retry scheduled. Manual watchdog has ~30 min latency — this alert closes the detection gap per QUA-822."
       }
       ```
     - Add agentId to `state.p1AlertedAgentIds`
   - Append to retryEntries: `{"agentId":"...","agentName":"...","errorDetectedAt":"<NOW>","retryFiredAt":null,"retryOutcome":null,"wakeupIssueId":null,"resolvedAt":null}`

**b. In state, retryFiredAt is null** (waiting for T+15):
   - If `NOW - errorDetectedAt >= 15 minutes`:
     - Create wakeup issue (see template below)
     - Set `retryFiredAt: NOW`, `wakeupIssueId: <created issue id>`, `retryOutcome: "pending"`
     - Post audit comment on QUA-51: `{"event":"auto_retry_fired","agentId":"...","agentName":"...","errorAt":"...","retryAt":"<NOW>","wakeupIssueId":"...","errorReason":"status=error, intervalSec=null"}`
   - If `NOW - errorDetectedAt < 15 minutes`: skip (still in window)

**c. In state, retryFiredAt set, retryOutcome === "pending"** (retry fired, awaiting outcome):
   - If `NOW - retryFiredAt < 10 minutes`: skip (give the wakeup time to take effect)
   - Else: agent is still in error after retry — set `retryOutcome: "error"`, `resolvedAt: NOW`
     - Post audit comment on QUA-51: `{"event":"auto_retry_failed","agentId":"...","agentName":"...","retryFiredAt":"...","checkedAt":"<NOW>","note":"Agent still in error after T+15 retry — manual resume required per QUA-40 Fix 1 path"}`
     - Remove entry from state.retryEntries
     - **Note:** P1 alert remains active in `p1AlertedAgentIds` (not cleared on retry failure — agent is still errored)

**d. In state, retryOutcome already set (error/success/recovered_before_retry):** skip (terminal state, already cleaned up in Step 3 or previous run)

### Step 5 — Stale executionRunId cleanup (N=30 min, HoE decision 2026-05-24)

```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?status=in_progress
```
For each in_progress issue where `updatedAt` is more than 30 minutes ago:
- Fetch assignee agent status
- If agent is in `error` or `idle`:
  - Attempt `POST /api/issues/{issueId}/release` (only works if you are the checkout owner)
  - If release succeeds: comment on the issue "Auto-released stale checkout (QUA-43 stale cleanup): {agentName} is {status}, >30min no update."
  - If release fails: comment "[STALE-FLAGGED] No activity >30min; agent {agentName} is {status}. Manual review needed."
  - Post audit entry on QUA-51 either way.
- If agent is `running`: skip (legitimate long-running task)
Update `state.staleCleanupLastRunAt = NOW`.

### Step 6 — Save state
```
PUT /api/issues/5096b50b-4d74-47c1-9d48-0bc3d38df8bd/documents/retry-state
{
  "title": "Retry State",
  "format": "markdown",
  "body": "# Error-State Auto-Retry State

_Managed by routine._

```json
{...updated state...}
```",
  "baseRevisionId": "<from Step 1>"
}
```
On PUT conflict (another run wrote first): do NOT overwrite — log a comment on QUA-51 and continue. State will re-sync next tick.

### Step 7 — Done
```
PATCH /api/issues/{THIS_EXECUTION_ISSUE_ID}
{ "status": "done", "comment": "Retry scan complete. Tracked: {N}. Retries fired this run: {N}. Recovered before retry: {N}. Stale cleanups: {N}. P1 alerts sent: {N}. P1 alerts resolved: {N}. Audit: [QUA-51](/QUA/issues/QUA-51)." }
```

---

## Wakeup issue template
```
POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "title": "[AUTO-RETRY] Scheduled health-check wake — {agentName}",
  "description": "**Automated 15-minute retry heartbeat** for {agentName} ({agentId}).\n\nThis agent entered error state at {errorDetectedAt} UTC. One-shot retry per Fix 2 of [QUA-40](/QUA/issues/QUA-40) ([QUA-43](/QUA/issues/QUA-43)).\n\nPick up and proceed with normal heartbeat. If you encounter the same error again, stop — further retries require manual resume (CEO ticket per Fix 1). Audit: [QUA-51](/QUA/issues/QUA-51).",
  "assigneeAgentId": "{erroredAgentId}",
  "projectId": "7b3d7d03-eea1-45df-8469-40dedfe71802",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "priority": "high",
  "status": "todo"
}
```

---

## Idempotency summary
| Scenario | Handled by |
|---|---|
| Agent recovers before T+15 | Step 3 — detected via set diff, entry removed, P1 recovery alert sent |
| Agent recovers after retry fired | Step 3 — outcome = success, entry removed, P1 recovery alert sent |
| Routine fires twice in same window | Step 4b — retryFiredAt prevents second fire |
| Concurrent routine runs | Step 6 — baseRevisionId PUT conflict detection |
| Duplicate P1 alert suppression | Step 4a — p1AlertedAgentIds set prevents repeat alerts |
| P1 alert on sustained error | Step 4a — only fires once per error cycle (not every tick) |


---

#### 409 Fallback — Stale-Lock Self-Disposition Recovery (QUA-397)

If the final PATCH to `done` returns 409 (checkoutRunId mismatch), do NOT immediately file a CEO cleanup ticket. Instead:

1. **Re-verify the execution issue state:**
   ```
   GET /api/issues/{THIS_EXECUTION_ISSUE_ID}
   ```

2. **Suppress if already resolved:**
   | Re-verified state | Action |
   |---|---|
   | `status` is `done` or `cancelled` | Issue already resolved. Exit silently. Do NOT file CEO cleanup ticket. |
   | `checkoutRunId` is `null` | Lock already released. Attempt PATCH to `done` once more. If it fails again, exit silently. |
   | `checkoutRunId` matches a different active run | Another run owns it and will self-dispose. Exit silently. |
   | Issue is still `in_progress` with stale non-null `checkoutRunId` | Genuinely stuck. File CEO cleanup ticket (existing escalation path). |

3. **Telemetry:** When suppressed, write a decision doc at `/opt/qtf/exec/decisions/` recording the suppression:
   ```
   [STALE-LOCK SELF-DISPOSITION SUPPRESSED] Execution issue {issueId} 409d on final PATCH.
   Re-verify at {verifyTime} shows status={currentStatus}, checkoutRunId={value|null}.
   CEO cleanup ticket suppressed. Reason: {terminal_status|lock_released|active_run}.
   ```

**This gate prevents no-op CEO cleanup tickets that burn budget (QUA-397, 8th instance of this ticket class).**
