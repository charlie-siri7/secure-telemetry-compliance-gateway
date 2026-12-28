using System.Data;
using Microsoft.Data.SqlClient;

namespace TelemetryGateway.Api.Data;

public interface ITenantSqlConnectionFactory {
    Task<SqlConnection> CreateOpenConnectionAsync(Guid? tenantId, CancellationToken ct = default);
}

public class TenantSqlConnectionFactory(IConfiguration configuration) : ITenantSqlConnectionFactory {
    private readonly string _connectionString = configuration["Sql:ConnectionString"]
        ?? throw new InvalidOperationException("Sql:ConnectionString is not configured.");

    public async Task<SqlConnection> CreateOpenConnectionAsync(Guid? tenantId, CancellationToken ct = default) {
        var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(ct);

        await using var cmd = connection.CreateCommand();
        cmd.CommandText = "EXEC sp_set_session_context @key = N'TenantId', @value = @TenantId, @read_only = 1;";
        cmd.Parameters.Add(new SqlParameter("@TenantId", SqlDbType.UniqueIdentifier) {
            Value = tenantId.HasValue ? tenantId.Value : DBNull.Value
        });

        await cmd.ExecuteNonQueryAsync(ct);
        return connection;
    }
}
