-- Verifies policy state, active TenantId context, and recent telemetry rows (good for post-deploy and post-cleanup checks).
-- RLS-scoped telemetry check for sqldb-tlgw-dev
-- Keeps TenantFilter enabled and sets TenantId in SESSION_CONTEXT within one batch.

SELECT
  name AS policy_name,
  is_enabled
FROM sys.security_policies
WHERE name = N'TenantFilter';

EXEC sys.sp_set_session_context
  @key = N'TenantId',
  @value = N'66...',
  @read_only = 0;

SELECT CAST(SESSION_CONTEXT(N'TenantId') AS nvarchar(64)) AS active_tenant_id;

SELECT TOP (20)
  LogId,
  TenantId,
  DeviceId,
  MetricName,
  MetricValue,
  RecordedAt,
  IngestedAt,
  PayloadJSON
FROM dbo.TelemetryLogs
ORDER BY RecordedAt DESC, LogId DESC;
