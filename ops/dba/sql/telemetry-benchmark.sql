-- Runs the 3-day aggregation with SET STATISTICS IO, TIME ON.
-- RLS-scoped Day 9 benchmark query (run with SSMS/Azure Data Studio Actual Plan or STATISTICS IO/TIME)
EXEC sys.sp_set_session_context
  @key = N'TenantId',
  @value = N'66...',
  @read_only = 0;

SET STATISTICS IO, TIME ON;

SELECT
  MetricName,
  COUNT(*) AS ReadingCount,
  MIN(MetricValue) AS MinVal,
  MAX(MetricValue) AS MaxVal,
  AVG(MetricValue) AS AvgVal
FROM dbo.TelemetryLogs
WHERE RecordedAt >= DATEADD(day, -3, SYSUTCDATETIME())
GROUP BY MetricName
ORDER BY ReadingCount DESC;
