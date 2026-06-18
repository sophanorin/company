---
name: "Watchdog: dedup pre-flight + 60-min lookback guard + auto-reset error→idle (Risk Monitor + Quant Researcher)"
assignee: "head-of-engineering"
recurring: true
---

TARGET AGENTS:
- Risk Monitor     (7cb8f1e8-a146-4ae9-9486-f4e451318159)
- Quant Researcher (39ff26d7-e866-4edf-b16c-58e7b6a7ad27)

STEP 1 — FETCH CURRENT STATE
GET each target agent. Record: id, name, status, lastErrorAt.

STEP 2 — 60-MIN DEDUP LOOKBACK GUARD (QUA-1479)
Query recent done execution issues for this routine:
  GET /api/companies/422db5c8-5cae-407e-a465-d26421f2b0b0/issues?q=Watchdog%3A+auto-reset+error%E2%86%92idle&status=done
  Filter client-side: createdAt within the past 60 minutes (N=60; 2× the 30-min fire interval).
  Let recentDone = matching issues.

If recentDone.length > 0:
  For each target agent evaluate the error predicate:
    isActive = (agent.status == "error") OR (agent.lastErrorAt != null AND agent.lastErrorAt > NOW minus 30 minutes)
  If ALL agents have isActive == false:
    Post comment on this execution issue:
      "routine_skipped_no_signal: agentId=<id>, agentName=<name>, agentStatus=<status>, lastErrorAt=<value-or-null>, skipWindowMinutes=60, recentDoneIssueId=<id>, timestamp=<ISO>. Recent done issue found within 60-min window; all agents passed predicate check (neither in error nor lastErrorAt within 30 min). No action taken."
    Mark this issue done. STOP HERE.

STEP 3 — CURRENT-STATE PRE-FLIGHT (original dedup, unchanged)
For each target agent:
  If status != "error" AND lastErrorAt == null -> mark as no_signal.
If ALL agents are no_signal:
  Post comment: "routine_skipped_no_signal: all targets already idle at evaluation time. No action taken."
  Mark this issue done. STOP HERE.

STEP 4 — MAIN ACTION (only if Steps 2 and 3 did not short-circuit)
For each target agent where status == "error" AND lastErrorAt == null:
  PATCH /api/agents/<agentId>: { "status": "idle" }
  Post comment confirming the reset.

STEP 5 — DISPOSE
Mark this execution issue done.
