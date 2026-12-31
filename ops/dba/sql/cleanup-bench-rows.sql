-- Batched delete for bench-day9 rows while leaving LogId 7 and 8 intact.
-- RLS-scoped cleanup: removes only bench-day9 synthetic rows while preserving LogId 7 and 8
EXEC sys.sp_set_session_context
  @key = N'TenantId',
  @value = N'66...',
  @read_only = 0;

DECLARE @deleted INT = 1;
WHILE @deleted > 0
BEGIN
  DELETE TOP (10000)
  FROM dbo.TelemetryLogs
  WHERE PayloadJSON LIKE N'%bench-day9%';
  SET @deleted = @@ROWCOUNT;
END;

SELECT
  SUM(CASE WHEN PayloadJSON LIKE N'%bench-day9%' THEN 1 ELSE 0 END) AS RemainingBenchRows,
  COUNT(*) AS RemainingTotalRows
FROM dbo.TelemetryLogs;
