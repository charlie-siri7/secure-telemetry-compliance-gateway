using System.Net;
using System.Security.Claims;
using System.Text;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc.Testing;
using TelemetryGateway.Api.Services;

namespace TelemetryGateway.Tests;

public class SecurityAndValidationTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly HttpClient _client;

    public SecurityAndValidationTests(WebApplicationFactory<Program> factory)
    {
        _client = factory.CreateClient();
    }

    [Fact]
    public async Task PostTelemetry_WithoutToken_Returns401Unauthorized()
    {
        var content = new StringContent("{}", Encoding.UTF8, "application/json");
        var response = await _client.PostAsync("/api/telemetry", content);

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task GetDevices_WithoutToken_Returns401Unauthorized()
    {
        var response = await _client.GetAsync("/api/devices");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public void TenantResolver_ReadsValidHeader_WhenClaimMissing()
    {
        var expectedTenantId = Guid.NewGuid();
        var context = new DefaultHttpContext();
        context.Request.Headers["X-Tenant-Id"] = expectedTenantId.ToString();

        var result = TenantResolver.GetTenantId(context);

        Assert.Equal(expectedTenantId, result);
    }

    [Fact]
    public void TenantResolver_PrefersJwtClaim_OverHeader()
    {
        var claimTenantId = Guid.NewGuid();
        var headerTenantId = Guid.NewGuid();

        var context = new DefaultHttpContext
        {
            User = new ClaimsPrincipal(new ClaimsIdentity(new[]
            {
                new Claim("tenant_id", claimTenantId.ToString())
            }))
        };
        context.Request.Headers["X-Tenant-Id"] = headerTenantId.ToString();

        var result = TenantResolver.GetTenantId(context);

        Assert.Equal(claimTenantId, result);
    }

    [Fact]
    public void TenantResolver_ReturnsNull_WhenHeaderIsInvalidGuid()
    {
        var context = new DefaultHttpContext();
        context.Request.Headers["X-Tenant-Id"] = "not-a-valid-guid";

        var result = TenantResolver.GetTenantId(context);

        Assert.Null(result);
    }
}
