param(
  [string]$ResourceGroup = "rg-tlgw-dev",
  [string]$ServerName = "sql-tlgw-dev-cs26",
  [string]$DatabaseName = "sqldb-tlgw-dev",
  [Parameter(Mandatory)][string]$StorageUri,
  [Parameter(Mandatory)][string]$AdminLogin,
  [Parameter(Mandatory)][string]$AdminPassword
)

$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd-HHmmss")
$blobUri = "$StorageUri/${DatabaseName}-${stamp}.bacpac"

az sql db export `
  --resource-group $ResourceGroup `
  --server $ServerName `
  --name $DatabaseName `
  --storage-key-type SharedAccessKey `
  --storage-key "<sas-or-account-key-from-env-or-kv>" `
  --storage-uri $blobUri `
  --admin-user $AdminLogin `
  --admin-password $AdminPassword
