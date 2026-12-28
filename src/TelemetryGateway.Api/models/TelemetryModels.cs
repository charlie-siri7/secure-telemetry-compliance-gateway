namespace TelemetryGateway.Api.Models;

public record DeviceDto(
    Guid DeviceId,
    Guid TenantId,
    string DeviceName,
    string DeviceType,
    bool IsActive,
    DateTime? LastSeenAt);

public record CreateDeviceRequest(
    string DeviceName,
    string DeviceType);

public record TelemetryLogDto(
    long LogId,
    Guid TenantId,
    Guid DeviceId,
    string MetricName,
    decimal MetricValue,
    string? PayloadJson,
    DateTime RecordedAt,
    DateTime IngestedAt);

public record IngestTelemetryRequest(
    Guid DeviceId,
    string MetricName,
    decimal MetricValue,
    string? PayloadJson,
    DateTime? RecordedAt);
