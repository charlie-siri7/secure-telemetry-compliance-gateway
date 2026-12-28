using System.Security.Claims;
using TelemetryGateway.Api.Data;
using TelemetryGateway.Api.Services;

namespace TelemetryGateway.Api.Middleware;

public class AuditLoggingMiddleware(RequestDelegate next, ILogger<AuditLoggingMiddleware> logger) {
    public async Task InvokeAsync(HttpContext context, ITenantSqlConnectionFactory dbFactory) {
        // Execute the rest of the pipeline first so we capture the final StatusCode
        await next(context);

        // Only audit authenticated /api/* requests
        if (!context.Request.Path.StartsWithSegments("/api") || context.User.Identity?.IsAuthenticated != true) {
            return;
        }

        var tenantId = TenantResolver.GetTenantId(context);
        if (tenantId is null) {
            return;
        }

        // Entra ID puts the caller's object ID in "oid" (or NameIdentifier)
        var actorObjectId =
            context.User.FindFirst("oid")?.Value ??
            context.User.FindFirst("http://schemas.microsoft.com/identity/claims/objectidentifier")?.Value ??
            context.User.FindFirst(ClaimTypes.NameIdentifier)?.Value ??
            "unknown";

        var action = context.Request.Method;
        var resource = context.Request.Path.Value ?? "/api";
        var statusCode = context.Response.StatusCode;

        try {
            await using var conn = await dbFactory.CreateOpenConnectionAsync(tenantId, context.RequestAborted);
            await using var cmd = conn.CreateCommand();
            cmd.CommandText = """
                INSERT INTO dbo.AuditEvents (TenantId, ActorObjectId, Action, Resource, StatusCode)
                VALUES (@TenantId, @ActorObjectId, @Action, @Resource, @StatusCode);
                """;

            cmd.Parameters.AddWithValue("@TenantId", tenantId.Value);
            cmd.Parameters.AddWithValue("@ActorObjectId", actorObjectId);
            cmd.Parameters.AddWithValue("@Action", action);
            cmd.Parameters.AddWithValue("@Resource", resource);
            cmd.Parameters.AddWithValue("@StatusCode", statusCode);

            await cmd.ExecuteNonQueryAsync(context.RequestAborted);
        } catch (Exception ex) {
            // Never crash an already-completed HTTP response if audit logging fails
            logger.LogError(ex, "Failed to write compliance audit event for {Action} {Resource}", action, resource);
        }
    }
}
