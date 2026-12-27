CREATE SCHEMA [Security];
GO

CREATE FUNCTION [Security].[fn_tenantAccessPredicate](@TenantId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
  SELECT 1 AS fn_tenantAccessPredicate_result
  WHERE TRY_CAST(SESSION_CONTEXT(N'TenantId') AS uniqueidentifier) = @TenantId;
GO

CREATE SECURITY POLICY [Security].[TenantFilter]
  ADD FILTER PREDICATE [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[Devices],
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[Devices] AFTER INSERT,
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[Devices] AFTER UPDATE,
  ADD FILTER PREDICATE [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[TelemetryLogs],
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[TelemetryLogs] AFTER INSERT,
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[TelemetryLogs] AFTER UPDATE,
  ADD FILTER PREDICATE [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[AuditEvents],
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[AuditEvents] AFTER INSERT,
  ADD BLOCK PREDICATE  [Security].[fn_tenantAccessPredicate]([TenantId]) ON [dbo].[AuditEvents] AFTER UPDATE
WITH (STATE = ON);
GO
