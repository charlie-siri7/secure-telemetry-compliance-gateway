param(
  [string]$Server = "sql-tlgw-dev-cs26.database.windows.net",
  [string]$Database = "sqldb-tlgw-dev",
  [int]$MinPages = 100
)

$token = (az account get-access-token --resource "https://database.windows.net/" --query accessToken -o tsv)

$fragSql = @"
SELECT
  OBJECT_SCHEMA_NAME(ips.object_id) + '.' + OBJECT_NAME(ips.object_id) AS TableName,
  i.name AS IndexName,
  ips.index_type_desc,
  ips.avg_fragmentation_in_percent,
  ips.page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') AS ips
LEFT JOIN sys.indexes AS i
  ON ips.object_id = i.object_id AND ips.index_id = i.index_id
WHERE ips.page_count >= $MinPages
ORDER BY ips.avg_fragmentation_in_percent DESC;
"@

Invoke-Sqlcmd -ServerInstance $Server -Database $Database -AccessToken $token -Query $fragSql |
  Format-Table -AutoSize
