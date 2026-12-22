[CmdletBinding()]
param(
    # Workspace that holds the deployed model (CSS-Reporting-Prod)
    [Parameter(Mandatory)] [string]$WorkspaceId,
    [Parameter(Mandatory)] [string]$ModelName,
    # OneLake address the model is committed with (Data-Dev wh_css) and the one it must read in this workspace
    [Parameter(Mandatory)] [string]$FromUrl,
    [Parameter(Mandatory)] [string]$ToUrl,
    [int]$TimeoutMinutes = 15
)

# Points a deployed Direct Lake on OneLake model at this environment's warehouse.
# Why: the model's OneLake address must be a literal in its expression (Direct Lake rejects a parameter there, so a
# deployment-pipeline parameter rule cannot change it), and Direct Lake on OneLake has no data source rules.
# The deployment pipeline therefore lands the model in Prod still reading Data-Dev; this rewrites the address in the
# deployed definition (getDefinition -> replace -> updateDefinition). Runs after every Reporting deploy; a no-op when
# the address is already right.

$ErrorActionPreference = 'Stop'
$api = 'https://api.fabric.microsoft.com/v1'
$token = az account get-access-token --resource 'https://api.fabric.microsoft.com' --query 'accessToken' -o tsv
$headers = @{ Authorization = "Bearer $token" }

function Wait-FabricOperation($response) {
    # Long-running calls answer 202 with a Location to poll; the result (if any) is at <operation>/result
    if ($response.StatusCode -ne 202) { return $response.Content }
    $operationUri = [string]$response.Headers['Location']
    $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
    do {
        Start-Sleep -Seconds 5
        $operation = Invoke-RestMethod -Method Get -Uri $operationUri -Headers $headers
    } while ($operation.status -in @('NotStarted', 'Running') -and (Get-Date) -lt $deadline)
    if ($operation.status -ne 'Succeeded') { throw "Operation $($operation.status): $($operation.error | ConvertTo-Json -Depth 5 -Compress)" }
    $result = Invoke-WebRequest -Method Get -Uri "$operationUri/result" -Headers $headers -SkipHttpErrorCheck
    if ($result.StatusCode -eq 200) { return $result.Content }
    return $null
}

# ── 1. Find the model ──
$models = (Invoke-RestMethod -Method Get -Uri "$api/workspaces/$WorkspaceId/semanticModels" -Headers $headers).value
$model = $models | Where-Object displayName -eq $ModelName
if (-not $model) { Write-Host "Model '$ModelName' is not in this workspace yet: nothing to rebind."; return }

# ── 2. Read its deployed definition (TMDL) ──
$response = Invoke-WebRequest -Method Post -Uri "$api/workspaces/$WorkspaceId/semanticModels/$($model.id)/getDefinition?format=TMDL" `
    -Headers $headers -SkipHttpErrorCheck
if ($response.StatusCode -ge 400) { throw "getDefinition failed ($($response.StatusCode)): $($response.Content)" }
$definition = (Wait-FabricOperation $response | ConvertFrom-Json).definition

# ── 3. Swap the OneLake address in the expression that holds it ──
$changed = $false
foreach ($part in $definition.parts) {
    if ($part.path -notlike '*.tmdl') { continue }
    $text = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($part.payload))
    if ($text.Contains($FromUrl)) {
        $part.payload = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($text.Replace($FromUrl, $ToUrl)))
        Write-Host "  $($part.path): $FromUrl → $ToUrl"
        $changed = $true
    }
}
if (-not $changed) { Write-Host "✅ $ModelName already reads $ToUrl."; return }

# ── 4. Write the whole definition back (updateDefinition replaces every part) ──
$body = @{ definition = @{ format = 'TMDL'; parts = @($definition.parts) } } | ConvertTo-Json -Depth 6
$response = Invoke-WebRequest -Method Post -Uri "$api/workspaces/$WorkspaceId/semanticModels/$($model.id)/updateDefinition" `
    -Headers $headers -ContentType 'application/json' -Body $body -SkipHttpErrorCheck
if ($response.StatusCode -ge 400) { throw "updateDefinition failed ($($response.StatusCode)): $($response.Content)" }
[void](Wait-FabricOperation $response)
Write-Host "✅ $ModelName now reads $ToUrl."
