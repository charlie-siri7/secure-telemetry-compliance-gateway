using Azure.Identity;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.Identity.Web;
using Scalar.AspNetCore;
using TelemetryGateway.Api.Data;
using TelemetryGateway.Api.Middleware;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.RateLimiting;

var builder = WebApplication.CreateBuilder(args);

// 1. Load secrets from Azure Key Vault in Staging/Production (Managed Identity)
//    Locally in Development, secrets are loaded from 'dotnet user-secrets'
var keyVaultUri = builder.Configuration["KeyVaultUri"];
if (!builder.Environment.IsDevelopment() && !string.IsNullOrWhiteSpace(keyVaultUri)) {
    builder.Configuration.AddAzureKeyVault(
        new Uri(keyVaultUri),
        new DefaultAzureCredential());
}


// 2. Entra ID JWT Bearer Authentication (reads Entra:Instance, Entra:TenantId, Entra:ClientId)
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddMicrosoftIdentityWebApi(builder.Configuration.GetSection("Entra"));

builder.Services.AddAuthorization();
builder.Services.AddSingleton<ITenantSqlConnectionFactory, TenantSqlConnectionFactory>();
builder.Services.AddControllers();
builder.Services.AddOpenApi();

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;

    options.AddFixedWindowLimiter("telemetry-fixed", opt =>
    {
        opt.PermitLimit = 100;
        opt.Window = TimeSpan.FromMinutes(1);
        opt.QueueProcessingOrder = QueueProcessingOrder.OldestFirst;
        opt.QueueLimit = 0;
    });
});


var app = builder.Build();

if (app.Environment.IsDevelopment()) {
    app.MapOpenApi();
    app.MapScalarApiReference();
}

app.UseHttpsRedirection();
app.UseAuthentication();
app.UseMiddleware<AuditLoggingMiddleware>();
app.UseAuthorization();
app.UseRateLimiter();
app.MapControllers();

app.MapGet("/health", () => Results.Ok(new
    {
        status = "Healthy",
        keyVaultLoaded = !string.IsNullOrWhiteSpace(app.Configuration["Sql:ConnectionString"])
    }
));

app.MapControllers();

app.Run();
public partial class Program { }