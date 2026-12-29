using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using TelemetryGateway.Api.Data;
using TelemetryGateway.Api.Models;
using TelemetryGateway.Api.Services;
using Microsoft.AspNetCore.RateLimiting;

namespace TelemetryGateway.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[EnableRateLimiting("telemetry-fixed")]
public class TelemetryController(ITenantSqlConnectionFactory dbFactory) : ControllerBase {
    [HttpGet]
    [Authorize(Roles = "Tenant.Admin,Data.Viewer")]
    public async Task<ActionResult<List<TelemetryLogDto>>> GetTelemetry(CancellationToken ct) {
        var tenantId = TenantResolver.GetTenantId(HttpContext);

        await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            SELECT TOP 100 LogId, TenantId, DeviceId, MetricName, MetricValue, PayloadJSON, RecordedAt, IngestedAt
            FROM dbo.TelemetryLogs
            ORDER BY RecordedAt DESC;
            """;

        var results = new List<TelemetryLogDto>();
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct)) {
            results.Add(new TelemetryLogDto(
                reader.GetInt64(0),
                reader.GetGuid(1),
                reader.GetGuid(2),
                reader.GetString(3),
                reader.GetDecimal(4),
                reader.IsDBNull(5) ? null : reader.GetString(5),
                reader.GetDateTime(6),
                reader.GetDateTime(7)));
        }

        return Ok(results);
    }

    [HttpPost]
    [Authorize(Roles = "Tenant.Admin,Device.Ingest")]
    public async Task<IActionResult> IngestTelemetry([FromBody] IngestTelemetryRequest request, CancellationToken ct)
    {
        var tenantId = TenantResolver.GetTenantId(HttpContext);
        if (tenantId is null) {
            return BadRequest(new { error = "Missing or invalid TenantId." });
        }
        await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, ct);

        // Verify device exists within the caller's RLS-scoped tenant
        await using (var checkCmd = conn.CreateCommand()) {
            checkCmd.CommandText = "SELECT COUNT(1) FROM dbo.Devices WHERE DeviceId = @DeviceId;";
            checkCmd.Parameters.AddWithValue("@DeviceId", request.DeviceId);
            var exists = (int)(await checkCmd.ExecuteScalarAsync(ct))! > 0;
            if (!exists) {
                return NotFound(new { error = "Device not found for this tenant." });
            }
        }

        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            INSERT INTO dbo.TelemetryLogs (TenantId, DeviceId, MetricName, MetricValue, PayloadJSON, RecordedAt)
            OUTPUT INSERTED.LogId
            VALUES (@TenantId, @DeviceId, @MetricName, @MetricValue, @PayloadJSON, @RecordedAt);
            """;

        cmd.Parameters.AddWithValue("@TenantId", tenantId.Value);
        cmd.Parameters.AddWithValue("@DeviceId", request.DeviceId);
        cmd.Parameters.AddWithValue("@MetricName", request.MetricName);
        cmd.Parameters.AddWithValue("@MetricValue", request.MetricValue);
        cmd.Parameters.AddWithValue("@PayloadJSON", (object?)request.PayloadJson ?? DBNull.Value);
        cmd.Parameters.AddWithValue("@RecordedAt", request.RecordedAt ?? DateTime.UtcNow);

        var logId = (long)(await cmd.ExecuteScalarAsync(ct))!;
        return Created($"/api/telemetry/{logId}", new { logId });
    }
}
