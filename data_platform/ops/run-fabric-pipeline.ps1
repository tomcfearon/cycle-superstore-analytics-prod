[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$WorkspaceId,
    [Parameter(Mandatory)] [string]$PipelineName,
    # Pipeline parameters as JSON, e.g. '{"force_full_load": true, "reprocess_days": 365}'
    [string]$ParametersJson = '{}',
    [int]$TimeoutMinutes = 120
)

# Runs a Fabric pipeline on demand (Job Scheduler API) and waits for it; fails the step if the run fails.
# Used by release-fabric.yml to run pl_load_marts in CSS-Data-Test. Never point this at an ingestion pipeline in Test:
# Test's lh_bronze is shortcuts to Dev, so an ingestion run would write into Dev's bronze.

$ErrorActionPreference = 'Stop'
$api = 'https://api.fabric.microsoft.com/v1'
$token = az account get-access-token --resource 'https://api.fabric.microsoft.com' --query 'accessToken' -o tsv
$headers = @{ Authorization = "Bearer $token" }

# ── 1. Find the pipeline by name ──
$pipelines = (Invoke-RestMethod -Method Get -Uri "$api/workspaces/$WorkspaceId/items?type=DataPipeline" -Headers $headers).value
$pipeline = $pipelines | Where-Object displayName -eq $PipelineName
if (-not $pipeline) { throw "Pipeline '$PipelineName' not found in workspace $WorkspaceId." }

# ── 2. Start the run with its parameters ──
$body = @{ executionData = @{ parameters = ($ParametersJson | ConvertFrom-Json -AsHashtable) } } | ConvertTo-Json -Depth 5
Write-Host "── Running $PipelineName with $ParametersJson ──"
$response = Invoke-WebRequest -Method Post -Uri "$api/workspaces/$WorkspaceId/items/$($pipeline.id)/jobs/instances?jobType=Pipeline" `
    -Headers $headers -ContentType 'application/json' -Body $body -SkipHttpErrorCheck
if ($response.StatusCode -ge 400) { throw "Run request failed ($($response.StatusCode)): $($response.Content)" }

# ── 3. Poll the job instance until it ends ──
$jobUri = [string]$response.Headers['Location']
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
do {
    Start-Sleep -Seconds 30
    $job = Invoke-RestMethod -Method Get -Uri $jobUri -Headers $headers
    Write-Host "  $(Get-Date -Format 'HH:mm:ss') status: $($job.status)"
} while ($job.status -in @('NotStarted', 'InProgress') -and (Get-Date) -lt $deadline)

if ($job.status -ne 'Completed') {
    throw "$PipelineName ended $($job.status): $($job.failureReason | ConvertTo-Json -Depth 5 -Compress)"
}
Write-Host "✅ $PipelineName completed ($($job.startTimeUtc) → $($job.endTimeUtc) UTC)."
