DECLARE @TenantA uniqueidentifier = '11111111-1111-1111-1111-111111111111';
DECLARE @TenantB uniqueidentifier = '22222222-2222-2222-2222-222222222222';
DECLARE @DeviceA uniqueidentifier = 'aaaa1111-1111-1111-1111-111111111111';
DECLARE @DeviceB uniqueidentifier = 'bbbb2222-2222-2222-2222-222222222222';

-- 1. Seed Tenants (Tenants table is not RLS-filtered)
INSERT INTO [dbo].[Tenants] ([TenantId], [Name], [EntraTenantId], [Status])
VALUES
  (@TenantA, N'Tenant A - MedTech', N'entra-tenant-a-placeholder', 'Active'),
  (@TenantB, N'Tenant B - GridOps', N'entra-tenant-b-placeholder', 'Active');

-- 2. Seed Tenant A data (requires Tenant A session context)
EXEC sp_set_session_context @key = N'TenantId', @value = @TenantA;

INSERT INTO [dbo].[Devices] ([DeviceId], [TenantId], [DeviceName], [DeviceType], [IsActive], [LastSeenAt])
VALUES (@DeviceA, @TenantA, N'Sensor-A1', N'Temperature', 1, SYSUTCDATETIME());

INSERT INTO [dbo].[TelemetryLogs] ([TenantId], [DeviceId], [MetricName], [MetricValue], [PayloadJSON], [RecordedAt])
VALUES (@TenantA, @DeviceA, N'TempC', 22.4500, N'{"unit":"C","zone":"lab-1"}', SYSUTCDATETIME());

INSERT INTO [dbo].[AuditEvents] ([TenantId], [ActorObjectId], [Action], [Resource], [StatusCode])
VALUES (@TenantA, N'admin-tenanta-oid', 'POST /api/telemetry', 'TelemetryLogs', 201);

-- 3. Seed Tenant B data (requires Tenant B session context)
EXEC sp_set_session_context @key = N'TenantId', @value = @TenantB;

INSERT INTO [dbo].[Devices] ([DeviceId], [TenantId], [DeviceName], [DeviceType], [IsActive], [LastSeenAt])
VALUES (@DeviceB, @TenantB, N'Sensor-B1', N'Voltage', 1, SYSUTCDATETIME());

INSERT INTO [dbo].[TelemetryLogs] ([TenantId], [DeviceId], [MetricName], [MetricValue], [PayloadJSON], [RecordedAt])
VALUES (@TenantB, @DeviceB, N'Volts', 240.1200, N'{"unit":"V","substation":"east"}', SYSUTCDATETIME());

INSERT INTO [dbo].[AuditEvents] ([TenantId], [ActorObjectId], [Action], [Resource], [StatusCode])
VALUES (@TenantB, N'viewer-tenantb-oid', 'GET /api/telemetry', 'TelemetryLogs', 200);

-- =====================================================================
-- RLS VERIFICATION TESTS
-- =====================================================================

-- Test 1: Fail-closed check (NULL context -> MUST return 0 rows)
EXEC sp_set_session_context @key = N'TenantId', @value = NULL;
SELECT 'Test 1 - NULL Context (Expect 0 rows)' AS TestCase, * FROM [dbo].[TelemetryLogs];

-- Test 2: Tenant A isolation (MUST return only Tenant A's TempC row)
EXEC sp_set_session_context @key = N'TenantId', @value = @TenantA;
SELECT 'Test 2 - Tenant A (Expect 1 row: TempC)' AS TestCase, * FROM [dbo].[TelemetryLogs];

-- Test 3: Tenant B isolation (MUST return only Tenant B's Volts row)
EXEC sp_set_session_context @key = N'TenantId', @value = @TenantB;
SELECT 'Test 3 - Tenant B (Expect 1 row: Volts)' AS TestCase, * FROM [dbo].[TelemetryLogs];
