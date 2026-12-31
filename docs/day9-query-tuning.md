$note = @"
# Day 9 Query Tuning Benchmark (`sqldb-tlgw-dev`)

- **RLS Policy:** ``TenantFilter`` remained enabled (``is_enabled = 1``); all queries set ``SESSION_CONTEXT('TenantId', '66...', 0)`` in the same batch.
- **Dataset:** 75,002 visible rows during testing (75,000 synthetic ``bench-day9`` rows seeded across three runs—two 25,000-row runs plus one 5 x 5,000 batched run—plus 2 pre-existing smoke rows, ``LogId`` 7 and 8). Post-cleanup state verified: ``RemainingBenchRows = 0``, ``RemainingTotalRows = 2``.
- **Index Added:** ``IX_TelemetryLogs_Tenant_RecordedAt_Covering`` on ``(TenantId, RecordedAt)`` with ``INCLUDE (MetricName, MetricValue)``.

| Metric | Before (``docs/day9-before.txt``) | After Run 1 | After Runs 2–4 (avg) | After Runs 1–4 (avg) |
| :--- | :--- | :--- | :--- | :--- |
| Scan count | 1 | 1 | 1 | 1 |
| Logical reads | 1,451 | 204 | 204 | 204 |
| CPU time (ms) | 0 (timer rounding) | 31 | 21.0 | 23.5 |
| Elapsed time (ms) | 628 | 18 | 30.0 | 27.0 |
| Matched rows (3-day window) | 24,775 | 24,765 | 24,765 | 24,765 |

- **Notes & Trade-offs:** Logical reads dropped by 85.9% (7.11x reduction) and mean elapsed time dropped by 95.7% (628 ms to 27.0 ms). Rolling ``SYSUTCDATETIME()`` windowing caused a 10-row drift between before and after runs. Trade-off is extra write amplification on ``POST /api/telemetry`` inserts.
"@
Set-Content -Path "docs/day9-query-tuning.md" -Value $note
