[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SqlServerFqdn,

    [Parameter(Mandatory)]
    [string]$SqlDatabase,

    [Parameter(Mandatory)]
    [string]$BuildId,

    [Parameter(Mandatory)]
    [string]$BuildReason,

    [string]$ConfirmReset = '',
    [string]$TestLogPath  = 'artifacts/css-dwh-test.log'
)

$ErrorActionPreference = 'Stop'

# ── 1. Initialize test log ───────────────────────────────────────────────────
$logDir = Split-Path -Path $TestLogPath -Parent
if ($logDir) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
"css-dwh-test pipeline run $BuildId (reason: $BuildReason)" | Out-File -FilePath $TestLogPath -Encoding utf8

# ── 2. Install SqlPackage and go-sqlcmd ──────────────────────────────────────
Write-Host '── Installing SqlPackage and sqlcmd ──'
dotnet tool install -g Microsoft.SqlPackage
$env:PATH = "$HOME/.dotnet/tools:$env:PATH"

Invoke-WebRequest `
    -Uri 'https://github.com/microsoft/go-sqlcmd/releases/latest/download/sqlcmd-linux-amd64.tar.bz2' `
    -OutFile 'sqlcmd.tar.bz2'
tar -xjf sqlcmd.tar.bz2
sudo install -m 755 sqlcmd /usr/local/bin/sqlcmd
sudo ln -sf /usr/local/bin/sqlcmd /usr/bin/sqlcmd
sqlcmd --version

# ── 3. Validate test target ──────────────────────────────────────────────────
Write-Host '── Validating test target ──'
if ($BuildReason -ne 'PullRequest' -and $ConfirmReset -ne 'RESET css-dwh-test') {
    throw 'Pipeline refused: Reset confirmation missing for manual run. Select "RESET css-dwh-test" to proceed.'
}
if ([string]::IsNullOrWhiteSpace($SqlServerFqdn)) {
    throw 'Server FQDN is empty.'
}

$preflightArgs = @(
    '-S', $SqlServerFqdn,
    '-d', $SqlDatabase,
    '--authentication-method', 'ActiveDirectoryAzCli',
    '-b', '-r1',
    '-Q', "SET NOCOUNT ON; IF DB_NAME() <> N'css-dwh-test' THROW 52150, 'Workflow refused: unexpected database.', 1; SELECT DB_NAME() AS database_name, ORIGINAL_LOGIN() AS original_login;"
)

# Retry the preflight in case the serverless database is waking up.
$maxAttempts = 3
for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
    & sqlcmd @preflightArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
    $exitCode = $LASTEXITCODE
    if ($exitCode -eq 0) { break }

    if ($attempt -eq $maxAttempts) {
        throw "Preflight failed after $maxAttempts attempts with exit code $exitCode."
    }

    Write-Host "Preflight failed with exit code $exitCode; retrying in 10 seconds (attempt $($attempt + 1)/$maxAttempts)..."
    Start-Sleep -Seconds 10
}

# ── 4. Build warehouse DACPAC ────────────────────────────────────────────────
Write-Host '── Building warehouse DACPAC ──'
& dotnet build 'css-dwh-project/css-dwh-project.sqlproj' -c Release 2>&1 | Tee-Object -FilePath $TestLogPath -Append
if ($LASTEXITCODE -ne 0) { throw "dotnet build failed with exit code $LASTEXITCODE." }

# ── 5. Publish warehouse DACPAC ──────────────────────────────────────────────
Write-Host '── Publishing warehouse DACPAC ──'
$sqlToken = az account get-access-token --resource 'https://database.windows.net' --query 'accessToken' -o tsv
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($sqlToken)) {
    throw 'Failed to acquire Azure SQL access token.'
}

$publishArgs = @(
    '/Action:Publish',
    '/SourceFile:css-dwh-project/bin/Release/css-dwh-project.dacpac',
    '/Profile:css-dwh-project/test.publish.xml',
    "/TargetServerName:$SqlServerFqdn",
    "/TargetDatabaseName:$SqlDatabase",
    "/AccessToken:$sqlToken"
)

& sqlpackage @publishArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
if ($LASTEXITCODE -ne 0) { throw "sqlpackage failed with exit code $LASTEXITCODE." }

# ── 6. Reset test database ───────────────────────────────────────────────────
Write-Host '── Resetting test database ──'
$resetArgs = @(
    '-S', $SqlServerFqdn,
    '-d', $SqlDatabase,
    '--authentication-method', 'ActiveDirectoryAzCli',
    '-b', '-r1',
    '-i', 'data_platform/tests/reset_test_database.sql'
)

& sqlcmd @resetArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
if ($LASTEXITCODE -ne 0) { throw "Reset script failed with exit code $LASTEXITCODE." }

# ── 7. Seed synthetic fixture ────────────────────────────────────────────────
Write-Host '── Seeding synthetic fixture ──'
$seedArgs = @(
    '-S', $SqlServerFqdn,
    '-d', $SqlDatabase,
    '--authentication-method', 'ActiveDirectoryAzCli',
    '-b', '-r1',
    '-i', 'data_platform/tests/seeds/seed_test_data.sql'
)

for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
    & sqlcmd @seedArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
    $exitCode = $LASTEXITCODE
    if ($exitCode -eq 0) { break }

    if ($attempt -eq $maxAttempts) {
        throw "Seed script failed after $maxAttempts attempts with exit code $exitCode."
    }

    Write-Host "Transient connection failure ($exitCode); retrying in 10 seconds (attempt $($attempt + 1)/$maxAttempts)..."
    Start-Sleep -Seconds 10
}

# ── 8. Run canonical warehouse load ──────────────────────────────────────────
Write-Host '── Running canonical warehouse load ──'
$loadArgs = @(
    '-S', $SqlServerFqdn,
    '-d', $SqlDatabase,
    '--authentication-method', 'ActiveDirectoryAzCli',
    '-b', '-r1',
    '-i', 'data_platform/scripts/runners/orchestration/load_warehouse_full.sql'
)

& sqlcmd @loadArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
if ($LASTEXITCODE -ne 0) { throw "Load script failed with exit code $LASTEXITCODE." }

# ── 9. Run warehouse assertions ──────────────────────────────────────────────
Write-Host '── Running warehouse assertions ──'
$assertArgs = @(
    '-S', $SqlServerFqdn,
    '-d', $SqlDatabase,
    '--authentication-method', 'ActiveDirectoryAzCli',
    '-b', '-r1',
    '-i', 'data_platform/tests/run_assertions.sql'
)

& sqlcmd @assertArgs 2>&1 | Tee-Object -FilePath $TestLogPath -Append
if ($LASTEXITCODE -ne 0) { throw "Assertions failed with exit code $LASTEXITCODE." }

Write-Host '✅ All warehouse tests passed.'