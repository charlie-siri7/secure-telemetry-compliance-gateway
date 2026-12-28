namespace TelemetryGateway.Api.Services;

public static class TenantResolver {
    public static Guid? GetTenantId(HttpContext httpContext) {
        var claimValue = httpContext.User.FindFirst("tenant_id")?.Value;
        if (Guid.TryParse(claimValue, out var claimTenantId)) {
            return claimTenantId;
        }

        if (httpContext.Request.Headers.TryGetValue("X-Tenant-Id", out var headerValue) &&
            Guid.TryParse(headerValue.FirstOrDefault(), out var headerTenantId)) {
            return headerTenantId;
        }

        return null;
    }
}
