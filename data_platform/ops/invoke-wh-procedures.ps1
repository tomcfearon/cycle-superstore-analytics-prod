[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$SqlEndpoint,
    # Comma-separated loader procedures, e.g. 'marts.usp_load_dim_product, marts.usp_load_fct_order_invoices'
    [Parameter(Mandatory)] [string]$Procedures,
    [string]$WarehouseName = 'wh_css'
)

# Quick reload after a schema change: runs the named loader procedures as full reloads (@ForceFullLoad = 1 where the
# procedure has that parameter; full-rebuild loaders without it just run). Used by release-fabric.yml so that a new
# column is filled on every row, not only on rows the incremental watermark picks up.

$ErrorActionPreference = 'Stop'

$names = $Procedures -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'none' }
if (-not $names) { Write-Host 'No procedures to run.'; return }

# Only schema.procedure names: they are pasted into SQL below, so nothing else is allowed through
foreach ($name in $names) {
    if ($name -notmatch '^\[?(int|marts)\]?\.\[?usp_load_\w+\]?$') { throw "Not a loader procedure name: '$name'" }
}

# Invoke-Sqlcmd with an Entra access token (SqlServer module 22+)
if (-not (Get-Module -ListAvailable -Name SqlServer)) {
    Install-Module -Name SqlServer -Scope CurrentUser -Force -AllowClobber
}
Import-Module SqlServer
$token = az account get-access-token --resource 'https://database.windows.net' --query 'accessToken' -o tsv
$connection = @{ ServerInstance = $SqlEndpoint; Database = $WarehouseName; AccessToken = $token; QueryTimeout = 0 }

foreach ($name in $names) {
    $quoted = ($name -replace '[\[\]]', '' -split '\.' | ForEach-Object { "[$_]" }) -join '.'
    # Does this loader take @ForceFullLoad? (incremental loaders do; full-rebuild loaders may not)
    $hasForce = Invoke-Sqlcmd @connection -Query "SELECT COUNT(*) AS n FROM sys.parameters WHERE object_id = OBJECT_ID(N'$quoted') AND name = N'@ForceFullLoad';"
    $sql = if ($hasForce.n -gt 0) { "EXECUTE $quoted @ForceFullLoad = 1;" } else { "EXECUTE $quoted;" }
    Write-Host "── $sql ──"
    # -Verbose shows the procedure's PRINT output (rows and duration)
    Invoke-Sqlcmd @connection -Query $sql -Verbose
}

# Refresh-status cards and date flags read the refresh log, so rebuild them after any reload
Write-Host '── EXECUTE [marts].[usp_load_warehouse_freshness]; ──'
Invoke-Sqlcmd @connection -Query 'EXECUTE [marts].[usp_load_warehouse_freshness];' -Verbose
Write-Host "✅ Reloaded: $($names -join ', ')"
