[CmdletBinding()]
param(
    # Workspace SQL connection string (Fabric portal: wh_css > Settings > SQL endpoint), e.g. xxxx.datawarehouse.fabric.microsoft.com
    [Parameter(Mandatory)]
    [string]$SqlEndpoint,

    [string]$WarehouseName  = 'wh_css',
    [string]$BronzeProject  = 'fabric/warehouse/lh_bronze_schema/lh_bronze_schema.sqlproj',
    [string]$ProjectPath    = 'fabric/warehouse/wh_css/wh_css.sqlproj',
    [string]$DacpacPath     = 'fabric/warehouse/wh_css/bin/Release/wh_css.dacpac',

    # Safe default: stop if a change would lose data (e.g. a column type change on a populated table).
    # marts/int tables are rebuilt by their loaders, so re-run with -AllowDataLoss when that is intended.
    [switch]$AllowDataLoss
)

# Publishes the wh_css schema to a Fabric Warehouse with a DACPAC.
# Why DACPAC and not Fabric Git sync / deployment pipelines: wh_css views read lh_bronze (Lakehouse SQL endpoint),
# and Microsoft documents warehouse-to-SQL-endpoint dependencies as unsupported in Git integration and deployment pipelines.

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

# ── 1. Build: bronze reference first (refreshes references/lh_bronze.dacpac), then the warehouse ──
Write-Host '── 1. Building lh_bronze reference and wh_css (Release) ──'
dotnet build $BronzeProject -c Release
dotnet build $ProjectPath -c Release

# ── 2. Install SqlPackage (Fabric Warehouse needs a current version) ──
Write-Host '── 2. Installing SqlPackage ──'
dotnet tool update -g Microsoft.SqlPackage
$env:PATH = "$HOME/.dotnet/tools:$env:PATH"

# ── 3. Token for the Fabric SQL endpoint (same audience as Azure SQL) ──
Write-Host '── 3. Acquiring access token ──'
$sqlToken = az account get-access-token --resource 'https://database.windows.net' --query 'accessToken' -o tsv

# ── 4. Publish. Fabric Warehouse is always running: no wake-up step needed (unlike serverless Azure SQL) ──
Write-Host "── 4. Publishing $DacpacPath to $WarehouseName on $SqlEndpoint ──"
$publishArgs = @(
    '/Action:Publish'
    "/SourceFile:$DacpacPath"
    "/TargetServerName:$SqlEndpoint"
    "/TargetDatabaseName:$WarehouseName"
    "/AccessToken:$sqlToken"
    "/p:BlockOnPossibleDataLoss=$(-not $AllowDataLoss)"
    '/p:DropObjectsNotInSource=False'
    '/p:CreateNewDatabase=False'
    '/p:ScriptDatabaseOptions=False'
)
sqlpackage @publishArgs

Write-Host "✅ $WarehouseName DACPAC published to $SqlEndpoint."
