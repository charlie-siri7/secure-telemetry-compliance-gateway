CREATE TABLE [dbo].[Tenants] (
  [TenantId] uniqueidentifier PRIMARY KEY NOT NULL DEFAULT (NEWID()),
  [Name] nvarchar(100) NOT NULL,
  [EntraTenantId] nvarchar(64) UNIQUE NOT NULL,
  [Status] varchar(20) NOT NULL DEFAULT 'Active',
  [CreatedAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE [dbo].[Devices] (
  [DeviceId] uniqueidentifier PRIMARY KEY NOT NULL DEFAULT (NEWID()),
  [TenantId] uniqueidentifier NOT NULL,
  [DeviceName] nvarchar(100) NOT NULL,
  [DeviceType] nvarchar(50) NOT NULL,
  [IsActive] bit NOT NULL DEFAULT (1),
  [LastSeenAt] datetime2 NULL
);
GO

CREATE TABLE [dbo].[TelemetryLogs] (
  [LogId] bigint PRIMARY KEY IDENTITY(1, 1),
  [TenantId] uniqueidentifier NOT NULL,
  [DeviceId] uniqueidentifier NOT NULL,
  [MetricName] nvarchar(50) NOT NULL,
  [MetricValue] decimal(18, 4) NOT NULL,
  [PayloadJSON] nvarchar(max) NULL,
  [RecordedAt] datetime2 NOT NULL,
  [IngestedAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
);
GO

CREATE TABLE [dbo].[AuditEvents] (
  [AuditId] bigint PRIMARY KEY IDENTITY(1, 1),
  [TenantId] uniqueidentifier NOT NULL,
  [ActorObjectId] nvarchar(64) NOT NULL,
  [Action] varchar(100) NOT NULL,
  [Resource] varchar(100) NOT NULL,
  [StatusCode] int NOT NULL,
  [OccurredAt] datetime2 NOT NULL DEFAULT (SYSUTCDATETIME())
);
GO

CREATE INDEX [IX_Devices_TenantId_IsActive]
  ON [dbo].[Devices] ([TenantId], [IsActive]);
GO

CREATE INDEX [IX_TelemetryLogs_TenantId_RecordedAt]
  ON [dbo].[TelemetryLogs] ([TenantId], [RecordedAt]);
GO

CREATE INDEX [IX_TelemetryLogs_IngestedAt]
  ON [dbo].[TelemetryLogs] ([IngestedAt]);
GO

CREATE INDEX [IX_AuditEvents_TenantId_OccurredAt]
  ON [dbo].[AuditEvents] ([TenantId], [OccurredAt]);
GO

ALTER TABLE [dbo].[Devices]
  ADD CONSTRAINT [FK_Devices_Tenants]
  FOREIGN KEY ([TenantId]) REFERENCES [dbo].[Tenants] ([TenantId]);
GO

ALTER TABLE [dbo].[TelemetryLogs]
  ADD CONSTRAINT [FK_TelemetryLogs_Tenants]
  FOREIGN KEY ([TenantId]) REFERENCES [dbo].[Tenants] ([TenantId]);
GO

ALTER TABLE [dbo].[TelemetryLogs]
  ADD CONSTRAINT [FK_TelemetryLogs_Devices]
  FOREIGN KEY ([DeviceId]) REFERENCES [dbo].[Devices] ([DeviceId]);
GO

ALTER TABLE [dbo].[AuditEvents]
  ADD CONSTRAINT [FK_AuditEvents_Tenants]
  FOREIGN KEY ([TenantId]) REFERENCES [dbo].[Tenants] ([TenantId]);
GO
