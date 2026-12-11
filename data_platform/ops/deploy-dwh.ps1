[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SqlServerFqdn,

    [Parameter(Mandatory)]
    [string]$SqlDatabase,

    [string]$ProjectPath = 'css-dwh-project/css-dwh-project.sqlproj',
    [string]$DacpacPath  = 'css-dwh-project/bin/Release/css-dwh-project.dacpac',
    [string]$WakeScript  = 'data_platform/ops/utility/wake_db.sql',
    [string]$AdfPrincipalName  = 'df-css-ana-prd-neu',
    [string]$FuncPrincipalName = 'func-css-ingest-prd-neu',
    [int]$ColdStartWaitSeconds = 90
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

# ── 1. Build Database Project (Release) ──────────────────────────────────────
Write-Host '── 1. Building Database Project (Release) ──'
dotnet build $ProjectPath -c Release

# ── 2. Install SqlPackage and sqlcmd ─────────────────────────────────────────
Write-Host '── 2. Installing SqlPackage and sqlcmd ──'
dotnet tool install -g Microsoft.SqlPackage
$env:PATH = "$HOME/.dotnet/tools:$env:PATH"

Invoke-WebRequest `
    -Uri 'https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb' `
    -OutFile 'packages-microsoft-prod.deb'
sudo dpkg -i packages-microsoft-prod.deb
sudo apt-get update -qq
$env:ACCEPT_EULA = 'Y'
sudo -E apt-get install -y sqlcmd

# ── 3. Get Azure SQL access token ────────────────────────────────────────────
Write-Host '── 3. Acquiring Azure SQL access token ──'
$sqlToken = az account get-access-token `
    --resource 'https://database.windows.net' `
    --query 'accessToken' -o tsv

# ── 4. Wake up Serverless Database ───────────────────────────────────────────
Write-Host '── 4. Waking up Serverless Database ──'
try {
    $PSNativeCommandUseErrorActionPreference = $false
    sqlcmd -S $SqlServerFqdn -d $SqlDatabase --access-token $sqlToken -i $WakeScript
}
catch {
    Write-Warning "Wake-up query returned an error (expected during serverless cold start): $_"
}
finally {
    $PSNativeCommandUseErrorActionPreference = $true
}

Write-Host "Waiting $ColdStartWaitSeconds seconds for cold start..."
Start-Sleep -Seconds $ColdStartWaitSeconds

# ── 5. Deploy DACPAC to Azure SQL ────────────────────────────────────────────
Write-Host '── 5. Deploying DACPAC to Azure SQL ──'
sqlpackage `
    /Action:Publish `
    /SourceFile:$DacpacPath `
    /TargetServerName:$SqlServerFqdn `
    /TargetDatabaseName:$SqlDatabase `
    /AccessToken:$sqlToken `
    /p:BlockOnPossibleDataLoss=False `
    /p:DropObjectsNotInSource=False `
    /p:CreateNewDatabase=False `
    /p:ScriptDatabaseOptions=False `
    /p:GenerateSmartDefaults=True `
    /v:AdfPrincipalName="$AdfPrincipalName" `
    /v:FuncPrincipalName="$FuncPrincipalName"

Write-Host '✅ DWH DACPAC deployed to Prod.'