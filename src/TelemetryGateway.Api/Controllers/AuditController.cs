using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TelemetryGateway.Api.Data;
using TelemetryGateway.Api.Services;

namespace TelemetryGateway.Api.Controllers;

public record AuditEventDto(
    long AuditId,
    Guid TenantId,
    string ActorObjectId,
    string Action,
    string Resource,
    int StatusCode,
    DateTime OccurredAt);

[ApiController]
[Route("api/[controller]")]
public class AuditController(ITenantSqlConnectionFactory dbFactory) : ControllerBase {
    [HttpGet]
    [Authorize(Roles = "Tenant.Admin")]
    public async Task<ActionResult<List<AuditEventDto>>> GetAuditEvents(CancellationToken ct) {
        var tenantId = TenantResolver.GetTenantId(HttpContext);

        await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            SELECT TOP 100 AuditId, TenantId, ActorObjectId, Action, Resource, StatusCode, OccurredAt
            FROM dbo.AuditEvents
            ORDER BY OccurredAt DESC;
            """;

        var results = new List<AuditEventDto>();
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct)) {
            results.Add(new AuditEventDto(
                reader.GetInt64(0),
                reader.GetGuid(1),
                reader.GetString(2),
                reader.GetString(3),
                reader.GetString(4),
                reader.GetInt32(5),
                reader.GetDateTime(6)
            ));
        }

        return Ok(results);
    }
}
