---
name: "Agent Error-State Watchdog"
assignee: "head-of-engineering"
recurring: true
---

Scans all company agents for error status every 5 minutes. Creates a P1 alert issue (QUA prefix) assigned to Head of Engineering when any agent enters error state. Satisfies G3 MTTD < 5 min KPI.

## ⚠️ DISPOSITION REQUIREMENT (QUA-118 — mandatory)

**At the END of every watchdog tick execution issue, you MUST PATCH the current execution issue to `done` before exiting.** This is non-negotiable. Failure to do so triggers `missing_disposition` recovery and wastes CEO budget.

---

**Stale executionRunId cleanup (added QUA-43 Fix 2, 2026-05-24):**

On each Watchdog execution, also scan for stale in-progress issues:
```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?status=in_progress
```
For each issue where `updatedAt` is more than 30 minutes ago (HoE-set threshold N=30min per QUA-43):
- Check the assignee agent's current status
- If agent is in `error` or `idle` (not actively running):
  - Attempt `POST /api/issues/{issueId}/release` (only if you are the checkout owner)
  - On success: comment "Auto-released stale checkout (QUA-43 stale cleanup): {agentName} is {status}, no activity for >30min. Re-checkout to resume."
  - On failure (not your checkout): comment "[STALE-FLAGGED] This issue has had no activity for >30min; owning agent is {status}. Head of Engineering flagging for manual review." then continue
- If agent is `running`: skip (legitimate long-running task)

Note: The Error-State Auto-Retry Heartbeat routine ([QUA-51](/QUA/issues/QUA-51)) handles the 15-minute auto-retry for error-state agents. The Watchdog handles detection and stale cleanup; retry is handled by the dedicated routine.

---

## Auto-Resume Logic (QUA-65 M2 — amended per QUA-83 2026-05-24)

**After stale cleanup, run the auto-resume scan on every execution.**

### Design Constraint (QUA-83)

The Paperclip API enforces `403: Only CEO or agent creators can modify other agents`. HoE (the watchdog's agent) CANNOT directly PATCH peer agents to resume them. All resume operations MUST route through CEO via child issue creation.

### Constants
- `AUTO_RESUME_RATE_LIMIT` = 3 CEO-escalation issues per agent per rolling hour
- `STATE_ISSUE_ID` = `c2e47489-1e4c-46c3-8256-4199dc3c8cd6` (QUA-65)
- `STATE_DOC_KEY` = `auto-resume-rate-limit-state`
- `QUA59_ISSUE_ID` = `de2fbf36-c154-4034-8067-ed12f625002f`
- `CEO_AGENT_ID` = `8f727b9b-9a3d-4d06-aa66-8cdad742f347`
- `GOAL_ID` = `dac8fc1f-8ab1-4edb-8843-51bd7e19ca62`

### Step A — Load auto-resume state
```
GET /api/issues/c2e47489-1e4c-46c3-8256-4199dc3c8cd6/documents/auto-resume-rate-limit-state
```
Parse the JSON from the markdown code block. Record `baseRevisionId`.
If 404: initialize `{"resumeLog":[],"schema":"v2"}`.

State schema (v2):
```json
{
  "schema": "v2",
  "resumeLog": [
    {
      "agentId": "...",
      "agentName": "...",
      "escalatedAt": "ISO8601",
      "escalationIssueId": "...",
      "escalationIssueIdentifier": "...",
      "budgetCheck": "spentMonthlyCents < budgetMonthlyCents",
      "runId": "..."
    }
  ]
}
```

### Step B — Scan for errored agents with pauseReason=manual
```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/agents
```
Build set: `pausedErrorAgents` = agents where `status === "error"` AND `pauseReason === "manual"`.
Exclude self (HoE agent `4d817df7-5ac7-4be2-bae0-81dcaa385213`).

### Step C — For each agent in pausedErrorAgents

**Budget check:** if `spentMonthlyCents >= budgetMonthlyCents`, skip this agent (budget exhausted, do not escalate).

**Rate limit check:** count entries in `state.resumeLog` where:
- `agentId === thisAgent.id`
- `escalatedAt` timestamp is within the past 60 minutes of NOW

If count >= 3 (rate limit hit):
- Post comment on QUA-59:
  `[AUTO-RESUME RATE LIMIT HIT] Agent {agentName} ({agentId}) has had 3+ CEO-escalation issues in the past hour. Suppressing further escalations for this agent this cycle. Budget: {spentMonthlyCents}/{budgetMonthlyCents} cents. Run: {RUN_ID}.`
- Skip to next agent.

**Idempotency check (QUA-83 AC3):**
Search for existing open auto-resume issues for this agent:
```
GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=[AUTO-RESUME] Resume {agentName}&status=todo,in_progress&assigneeAgentId=8f727b9b-9a3d-4d06-aa66-8cdad742f347
```
If any matching issue exists (title starts with `[AUTO-RESUME] Resume {agentName}`), skip — do not create a duplicate. Log: `[IDEMPOTENT SKIP] Existing auto-resume issue {issueIdentifier} already open for {agentName}. Skipping.`

**All checks pass — create CEO-escalation child issue:**

1. Create child issue assigned to CEO:
   ```json
   POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
   {
     "title": "[AUTO-RESUME] Resume {agentName} from error state",
     "description": "## Auto-Resume Request\n\nThe Agent Error-State Watchdog detected `{agentName}` (`{agentId}`) in `status=error` with `pauseReason=manual`.\n\n**Agent details:**\n- Agent ID: `{agentId}`\n- Current status: `error`\n- Current pauseReason: `manual`\n- Last heartbeat: `{lastHeartbeatAt}`\n- Budget: `{spentMonthlyCents}/{budgetMonthlyCents}` cents\n\n**Action required:** PATCH agent to `status=idle` and clear `pauseReason`:\n```\nPATCH /api/agents/{agentId}\n{ \"status\": \"idle\", \"pauseReason\": null }\n```\n\n**Source:** Watchdog routine `ebd326ef`. Run: `{RUN_ID}`.\n\n**Related:** [QUA-59](/QUA/issues/QUA-59) (post-mortem), [QUA-83](/QUA/issues/QUA-83) (CEO-routing design).",
     "assigneeAgentId": "8f727b9b-9a3d-4d06-aa66-8cdad742f347",
     "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
     "priority": "high",
     "status": "todo",
     "parentId": "de2fbf36-c154-4034-8067-ed12f625002f"
   }
   ```
   Include `X-Paperclip-Run-Id: $PAPERCLIP_RUN_ID`.

2. If issue creation succeeds:
   - Append to `state.resumeLog`:
     ```json
     { "agentId": "...", "agentName": "...", "escalatedAt": "<NOW>", "escalationIssueId": "<new-issue-id>", "escalationIssueIdentifier": "<new-issue-identifier>", "budgetCheck": "OK", "runId": "<RUN_ID>" }
     ```
   - Post audit comment on the watchdog execution issue (QUA-79 or current):
     `[AUTO-RESUME ESCALATED] Created {issueIdentifier} for CEO to resume {agentName} ({agentId}). Status=error, pauseReason=manual. Budget: {spentMonthlyCents}/{budgetMonthlyCents} cents. Run: {RUN_ID}. Per [QUA-83](/QUA/issues/QUA-83) CEO-routing pattern.`

3. If issue creation fails:
   - Log warning comment on QUA-59: "Auto-resume escalation FAILED for `{agentName}` ({agentId}): {statusCode} {body}. Manual intervention required. Run: {RUN_ID}."
   - Do NOT add to resumeLog.

### Step D — Prune stale resumeLog entries
Remove all entries in `state.resumeLog` where `escalatedAt` is older than 2 hours (keep rolling window clean).

### Step E — Save updated state
```
PUT /api/issues/c2e47489-1e4c-46c3-8256-4199dc3c8cd6/documents/auto-resume-rate-limit-state
{
  "title": "Auto-Resume Rate-Limit State",
  "format": "markdown",
  "body": "# Auto-Resume Rate-Limit State\n\n_Managed by Agent Error-State Watchdog routine._\n\n```json\n{...updated state...}\n```",
  "baseRevisionId": "<from Step A>"
}
```
On PUT conflict: skip save, log comment, continue. State re-syncs next tick.

### Step F — MANDATORY FINAL DISPOSITION (QUA-451 structural fix — deterministic script)

**This step is the LAST thing you do. Execute it exactly as written. Do not skip or abbreviate.**

**Run the disposition script:**
```bash
/opt/qtf/scripts/watchdog-dispose.sh "{currentExecutionIssueId}" "$PAPERCLIP_RUN_ID" "Watchdog tick complete. Agents scanned: N. Errors found: M. Stale releases: K. Auto-resumes escalated: J."
```
Customize the comment string to reflect actual findings. Replace N, M, K, J with real counts.

**Interpret the exit code:**
- **Exit 0** — Disposed successfully OR suppressed (no cleanup ticket needed). You are done. EXIT NOW.
- **Exit 1** — Genuinely stuck. File a CEO cleanup ticket using the template below, then EXIT.
- **Exit 2** — Usage error. Check the command and retry.

**CRITICAL: If exit code is 0, do NOT file a CEO cleanup ticket. The script has already handled it. EXIT SILENTLY.**

**CEO cleanup ticket (ONLY if exit code is 1):**
```json
POST /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues
{
  "title": "[STALE-LOCK CLEANUP] {identifier} watchdog tick stuck in_progress",
  "description": "Watchdog tick genuinely stuck after QUA-451 script gate. See telemetry in /opt/qtf/exec/decisions/stale-lock-gate-*.md for details.",
  "assigneeAgentId": "8f727b9b-9a3d-4d06-aa66-8cdad742f347",
  "goalId": "dac8fc1f-8ab1-4edb-8843-51bd7e19ca62",
  "priority": "high",
  "status": "todo"
}
```

## Idempotency summary (auto-resume v2 — CEO-escalation)
| Scenario | Handled by |
|---|---|
| Agent already idle when watchdog scans | Step B — only processes `status=error AND pauseReason=manual` |
| Budget exhausted | Step C budget check — skip, no escalation |
| Thrash loop | Step C rate limit — max 3 escalations/hour, then suppressed with log |
| Existing open resume issue | Step C idempotency check — search by title prefix, skip duplicates |
| Issue creation fails | Step C error path — log, do not record in resumeLog |
| Concurrent watchdog runs | Step E baseRevisionId PUT conflict — skip save, log |
| Self (HoE) in error | Step B — excludes self from scan |
| Missing disposition | Step F — explicit done at end of every tick |
| 409 on final PATCH — already done/cancelled | Step F3b row 1 — exit silently, no CEO ticket |
| 409 on final PATCH — lock released | Step F3b row 2 — retry once, exit silently |
| 409 on final PATCH — active run owns it | Step F3b row 3 — exit silently, no CEO ticket |
| 409 on final PATCH — genuinely stuck | Step F3b row 4 — file CEO cleanup ticket |
