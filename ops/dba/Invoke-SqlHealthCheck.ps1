param(
  [string]$Server = "sql-tlgw-dev-cs26.database.windows.net",
  [string]$Database = "sqldb-tlgw-dev",
  [double]$CpuThresholdPct = 80
)

$token = (az account get-access-token --resource "https://database.windows.net/" --query accessToken -o tsv)

$healthSql = @"
SELECT TOP (5)
  end_time,
  avg_cpu_percent,
  avg_data_io_percent,
  avg_log_write_percent,
  dtu_limit
FROM sys.dm_db_resource_stats
ORDER BY end_time DESC;
"@

$rows = Invoke-Sqlcmd -ServerInstance $Server -Database $Database -AccessToken $token -Query $healthSql
$rows | Format-Table -AutoSize

$maxCpu = ($rows | Measure-Object -Property avg_cpu_percent -Maximum).Maximum
if ($maxCpu -ge $CpuThresholdPct) {
  Write-Warning "HIGH CPU ALERT: max avg_cpu_percent=$maxCpu% (>= $CpuThresholdPct%)"
  exit 1
}
