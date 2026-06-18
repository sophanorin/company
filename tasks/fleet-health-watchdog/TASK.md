---
name: "Fleet Health Watchdog"
assignee: "head-of-engineering"
recurring: true
---

Check fleet adapter health (port 9100), Risk Monitor health (port 9101), and trader process status.

**Incident filing rules (dedup required):**
Before filing any new P1 issue, search for existing open critical/high issues covering the same condition:
  GET /api/companies/{companyId}/issues?q=Risk+Monitor&status=todo,in_progress&priority=critical
  GET /api/companies/{companyId}/issues?q=fleet+adapter&status=todo,in_progress&priority=critical

- If a matching open P1 exists: POST a timestamped status comment to that existing issue. Do NOT create a new one.
- Only create a new P1 if no matching open issue exists.
- Canonical tracking issues: QUA-1562 (Risk Monitor down), QUA-1544 (fleet adapter/trader outage).

File P1 to CEO (8f727b9b-9a3d-4d06-aa66-8cdad742f347) if any adapter is unreachable or any trader process is down for >5 min. Mean time to detect < 5 min per G3 KPI.
