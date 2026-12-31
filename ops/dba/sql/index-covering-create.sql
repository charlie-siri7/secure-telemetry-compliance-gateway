-- Idempotent CREATE NONCLUSTERED INDEX for IX_TelemetryLogs_Tenant_RecordedAt_Covering.
-- Schema/migration DDL: covering composite index for tenant time-range telemetry reads
IF NOT EXISTS (
  SELECT 1
  FROM sys.indexes
  WHERE name = N'IX_TelemetryLogs_Tenant_RecordedAt_Covering'
    AND object_id = OBJECT_ID(N'dbo.TelemetryLogs')
)
BEGIN
  CREATE NONCLUSTERED INDEX IX_TelemetryLogs_Tenant_RecordedAt_Covering
  ON dbo.TelemetryLogs (TenantId, RecordedAt)
  INCLUDE (MetricName, MetricValue);
END;
