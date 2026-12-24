CREATE TABLE [Tenants] (
  [TenantId] uniqueIdentifier PRIMARY KEY NOT NULL DEFAULT (NEWID()),
  [Name] nvarchar(100) NOT NULL,
  [EntraTenantId] nvarchar(64) UNIQUE NOT NULL,
  [Status] varchar(20) NOT NULL DEFAULT 'Active',
  [CreatedAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
)
GO

CREATE TABLE [Devices] (
  [DeviceId] uniqueidentifier PRIMARY KEY NOT NULL DEFAULT (NEWID()),
  [TenantId] uniqueIdentifier NOT NULL,
  [DeviceName] nvarchar(100) NOT NULL,
  [DeviceType] nvarchar(50) NOT NULL,
  [IsActive] bit NOT NULL DEFAULT (1),
  [LastSeenAt] datetime2
)
GO

CREATE TABLE [TelemetryLogs] (
  [LogId] bigint PRIMARY KEY IDENTITY(1, 1),
  [TenantId] uniqueIdentifier NOT NULL,
  [DeviceId] uniqueIdentifier NOT NULL,
  [MetricName] nvarchar(50) NOT NULL,
  [MetricValue] Decimal(18,4) NOT NULL,
  [PayloadJSON] nvarchar(max),
  [RecordedAt] datetime2 NOT NULL,
  [IngestedAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
)
GO

CREATE TABLE [AuditEvents] (
  [AuditId] bigint PRIMARY KEY IDENTITY(1, 1),
  [TenantId] uniqueIdentifier NOT NULL,
  [ActorObjectId] nvarchar(64) NOT NULL,
  [Action] varchar(100) NOT NULL,
  [Resource] varchar(100) NOT NULL,
  [StatusCode] int NOT NULL,
  [OccurredAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
)
GO

CREATE INDEX [IX_Devices_TenantId_IsActive] ON [Devices] ("TenantId", "IsActive")
GO

CREATE INDEX [IX_TelemetryLogs_TenantId_RecordedAt] ON [TelemetryLogs] ("TenantId", "RecordedAt")
GO

CREATE INDEX [IX_TelemetryLogs_IngestedAt] ON [TelemetryLogs] ("IngestedAt")
GO

CREATE INDEX [IX_TelemetryLogs_TenantId_OccurredAt] ON [AuditEvents] ("TenantId", "OccurredAt")
GO

ALTER TABLE [Devices] ADD FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([TenantId])
GO

ALTER TABLE [TelemetryLogs] ADD FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([TenantId])
GO

ALTER TABLE [TelemetryLogs] ADD FOREIGN KEY ([DeviceId]) REFERENCES [Devices] ([DeviceId])
GO

ALTER TABLE [AuditEvents] ADD FOREIGN KEY ([TenantId]) REFERENCES [Tenants] ([TenantId])
GO
