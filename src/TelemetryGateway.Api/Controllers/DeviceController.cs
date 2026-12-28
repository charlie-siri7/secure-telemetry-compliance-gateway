using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TelemetryGateway.Api.Data;
using TelemetryGateway.Api.Models;
using TelemetryGateway.Api.Services;

namespace TelemetryGateway.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DevicesController(ITenantSqlConnectionFactory dbFactory) : ControllerBase
{
    [HttpGet]
    [Authorize(Roles = "Tenant.Admin,Data.Viewer")]
    public async Task<ActionResult<List<DeviceDto>>> GetDevices(CancellationToken ct) {
        var tenantId = TenantResolver.GetTenantId(HttpContext);

        await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            SELECT DeviceId, TenantId, DeviceName, DeviceType, IsActive, LastSeenAt
            FROM dbo.Devices
            ORDER BY DeviceName;
            """;

        var results = new List<DeviceDto>();
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct)) {
            results.Add(new DeviceDto(
                reader.GetGuid(0),
                reader.GetGuid(1),
                reader.GetString(2),
                reader.GetString(3),
                reader.GetBoolean(4),
                reader.IsDBNull(5) ? null : reader.GetDateTime(5)
            ));
        }

        return Ok(results);
    }

    [HttpPost]
    [Authorize(Roles = "Tenant.Admin")]
    public async Task<IActionResult> RegisterDevice([FromBody] CreateDeviceRequest request, CancellationToken ct)
    {
        var tenantId = TenantResolver.GetTenantId(HttpContext);
        if (tenantId is null)
        {
            return BadRequest(new { error = "Missing or invalid TenantId." });
        }

        await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            INSERT INTO dbo.Devices (TenantId, DeviceName, DeviceType)
            OUTPUT INSERTED.DeviceId
            VALUES (@TenantId, @DeviceName, @DeviceType);
            """;

        cmd.Parameters.AddWithValue("@TenantId", tenantId.Value);
        cmd.Parameters.AddWithValue("@DeviceName", request.DeviceName);
        cmd.Parameters.AddWithValue("@DeviceType", request.DeviceType);

        var deviceId = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
        return Created($"/api/devices/{deviceId}", new { deviceId });
    }
}
