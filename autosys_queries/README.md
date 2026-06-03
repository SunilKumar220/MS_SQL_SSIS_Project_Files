# AutoSys Failure Query Scripts

Reusable SQL scripts for querying AutoSys job failures from the AEDB (AutoSys Event Database).

## Scripts

| Script | Purpose |
|--------|---------|
| `get_failures_by_date.sql` | List every failed/terminated job on a given date, including the error string from the alarm table. Supports both the **r11+ schema** (`ujo_*` tables) and the **legacy schema** (`event`/`alarm` tables). |
| `get_failure_summary_by_date.sql` | Aggregated failure counts grouped by job, error string, and machine — useful for spotting patterns and top offenders. |

## Quick Start

1. Open the script in your SQL client connected to the **AEDB**.
2. Set `@TargetDate` to the date you want to inspect (e.g. `'2026-06-02'`).
3. Run the query.

### Schema Versions

- **CA Workload Automation AE r11.x+** — uses `ujo_job`, `ujo_jobst`, `ujo_alarm` tables. This is the default in both scripts.
- **Legacy / pre-r11** — uses `job`, `event`, `alarm` tables. In `get_failures_by_date.sql`, uncomment Section B and comment out Section A.

### Status Codes

| Code | Meaning |
|------|---------|
| 1 | STARTING |
| 3 | RESTART |
| 4 | RUNNING |
| 5 | SUCCESS |
| 6 | ON_ICE |
| 7 | FAILURE |
| 8 | TERMINATED |
| 9 | ON_HOLD |
| 11 | QUE_WAIT |
| 14 | WAIT_REPLY |
