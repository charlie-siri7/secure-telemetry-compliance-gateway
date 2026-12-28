-- 1. Remove the stray cross-tenant test row (set Tenant B context so RLS lets you delete it)
EXEC sp_set_session_context @key = N'TenantId', @value = '22222222-2222-2222-2222-222222222222';
DELETE FROM dbo.TelemetryLogs WHERE LogId = 4;

-- 2. Add a unique constraint on (TenantId, DeviceId) in dbo.Devices
ALTER TABLE dbo.Devices
ADD CONSTRAINT UQ_Devices_TenantId_DeviceId UNIQUE (TenantId, DeviceId);

-- 3. Drop the old single-column FK and add the composite FK
-- (If your FK has a different auto-generated name, check it with: EXEC sp_fkeys 'Devices';)
DECLARE @fkName NVARCHAR(128);
SELECT @fkName = fk.name
FROM sys.foreign_keys fk
WHERE fk.parent_object_id = OBJECT_ID('dbo.TelemetryLogs')
  AND fk.referenced_object_id = OBJECT_ID('dbo.Devices');

IF @fkName IS NOT NULL
    EXEC('ALTER TABLE dbo.TelemetryLogs DROP CONSTRAINT ' + @fkName);

ALTER TABLE dbo.TelemetryLogs
ADD CONSTRAINT FK_TelemetryLogs_Devices_TenantScoped
FOREIGN KEY (TenantId, DeviceId) REFERENCES dbo.Devices (TenantId, DeviceId);
