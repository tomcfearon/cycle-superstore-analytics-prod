[CmdletBinding()]
param(
    # Fabric deployment pipeline (CSS-Data or CSS-Reporting) and the two stages to deploy between, by display name
    [Parameter(Mandatory)] [string]$DeploymentPipelineId,
    [Parameter(Mandatory)] [string]$SourceStageName,
    [Parameter(Mandatory)] [string]$TargetStageName,

    # Never deployed by the deployment pipeline:
    #   Warehouse  - wh_css is deployed only by the DACPAC (deploy-wh-fabric.ps1)
    #   Lakehouse  - lh_bronze is deployed once, then left out (redeploying can remove shortcuts in the target)
    #   SQLEndpoint - comes with its lakehouse/warehouse, not deployable on its own
    [string[]]$ExcludeItemTypes = @('Warehouse', 'Lakehouse', 'SQLEndpoint'),
    # One-off migration notebooks that must not reach Test/Prod
    [string[]]$ExcludeItemNames = @('state_temp_tables'),

    [string]$Note = "Azure DevOps release $env:BUILD_BUILDNUMBER",
    [int]$TimeoutMinutes = 30
)

# Deploys every item of one deployment-pipeline stage to the next stage, except the excluded types and names.
# Same as ticking "Select all" in the portal and unticking wh_css / lh_bronze / migration notebooks.
# Runs inside AzureCLI@2: the service connection's principal must be allowed to use Fabric APIs (tenant setting),
# be Admin of the deployment pipeline, and Contributor in both stage workspaces.

$ErrorActionPreference = 'Stop'
$api = 'https://api.fabric.microsoft.com/v1'
$token = az account get-access-token --resource 'https://api.fabric.microsoft.com' --query 'accessToken' -o tsv
$headers = @{ Authorization = "Bearer $token" }

function Get-FabricPaged([string]$Uri) {
    # Follows continuationUri so long item lists are read in full
    $all = @()
    while ($Uri) {
        $page = Invoke-RestMethod -Method Get -Uri $Uri -Headers $headers
        $all += $page.value
        $Uri = $page.continuationUri
    }
    return $all
}

# ── 1. Resolve the stage ids from their names ──
$stages = Get-FabricPaged "$api/deploymentPipelines/$DeploymentPipelineId/stages"
$source = $stages | Where-Object displayName -eq $SourceStageName
$target = $stages | Where-Object displayName -eq $TargetStageName
if (-not $source -or -not $target) {
    throw "Stage '$SourceStageName' or '$TargetStageName' not found. Stages: $($stages.displayName -join ', ')"
}

# ── 2. Pick the items to deploy ──
$items = Get-FabricPaged "$api/deploymentPipelines/$DeploymentPipelineId/stages/$($source.id)/items"
$toDeploy = $items | Where-Object { $_.itemType -notin $ExcludeItemTypes -and $_.itemDisplayName -notin $ExcludeItemNames }
$skipped = $items | Where-Object { $_ -notin $toDeploy }
Write-Host "── Deploying $($toDeploy.Count) items: $($source.workspaceName) → $($target.workspaceName) ──"
$toDeploy | Sort-Object itemType, itemDisplayName | ForEach-Object { Write-Host "  + $($_.itemType) $($_.itemDisplayName)" }
$skipped  | Sort-Object itemType, itemDisplayName | ForEach-Object { Write-Host "  - skipped $($_.itemType) $($_.itemDisplayName)" }
if (-not $toDeploy) { Write-Host 'Nothing to deploy.'; return }

# ── 3. Start the deployment (long-running operation) ──
$body = @{
    sourceStageId = $source.id
    targetStageId = $target.id
    items         = @($toDeploy | ForEach-Object { @{ sourceItemId = $_.itemId; itemType = $_.itemType } })
    note          = $Note.Substring(0, [Math]::Min($Note.Length, 1024))
} | ConvertTo-Json -Depth 5
$response = Invoke-WebRequest -Method Post -Uri "$api/deploymentPipelines/$DeploymentPipelineId/deploy" `
    -Headers $headers -ContentType 'application/json' -Body $body -SkipHttpErrorCheck
if ($response.StatusCode -ge 400) { throw "Deploy request failed ($($response.StatusCode)): $($response.Content)" }

# ── 4. Wait for it to finish ──
$operationUri = [string]$response.Headers['Location']
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
do {
    Start-Sleep -Seconds 15
    $operation = Invoke-RestMethod -Method Get -Uri $operationUri -Headers $headers
    Write-Host "  status: $($operation.status)"
} while ($operation.status -in @('NotStarted', 'Running') -and (Get-Date) -lt $deadline)

if ($operation.status -ne 'Succeeded') {
    throw "Deployment $($operation.status): $($operation.error | ConvertTo-Json -Depth 5 -Compress)"
}
Write-Host "✅ Deployed $($source.workspaceName) → $($target.workspaceName)."
