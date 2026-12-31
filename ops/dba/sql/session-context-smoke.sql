-- Adds dbo.Devices visibility alongside the telemetry read.
-- RLS-scoped smoke check (TenantFilter remains enabled; requires TenantId in SESSION_CONTEXT)
EXEC sys.sp_set_session_context
  @key = N'TenantId',
  @value = N'66...',
  @read_only = 0;

SELECT SESSION_CONTEXT(N'TenantId') AS ActiveTenantId;

SELECT TOP (10) DeviceId, TenantId, DeviceName, IsActive
FROM dbo.Devices;

SELECT TOP (20) LogId, TenantId, DeviceId, MetricName, MetricValue, RecordedAt
FROM dbo.TelemetryLogs
ORDER BY RecordedAt DESC;
