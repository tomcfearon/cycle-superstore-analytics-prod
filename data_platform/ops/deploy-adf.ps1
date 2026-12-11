[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$FactoryName,

    [Parameter(Mandatory)]
    [string]$ResourceGroup,

    [string]$AdfPath = 'data_platform/adf'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$tmpFile = Join-Path ([System.IO.Path]::GetTempPath()) 'adf-resource.json'

function Write-TempJson {
    param([Parameter(Mandatory)]$Object)
    $json = $Object | ConvertTo-Json -Depth 100 -Compress
    Set-Content -Path $tmpFile -Value $json -Encoding utf8NoBOM
}

function Get-GitResourceNames {
    param([string]$Folder)
    Get-ChildItem -Path (Join-Path $AdfPath "$Folder/*.json") -ErrorAction SilentlyContinue |
        ForEach-Object { (Get-Content $_.FullName -Raw | ConvertFrom-Json).name }
}

Write-Host '── Installing Azure Data Factory CLI extension ──'
az extension add --name datafactory --yes 2>$null

# ── Phase 1 — Stop active triggers before making changes ─────────────────────
Write-Host '── Phase 1: Stopping active triggers ──'
$activeTriggers = az datafactory trigger list `
    --factory-name $FactoryName --resource-group $ResourceGroup `
    --query "[?properties.runtimeState=='Started'].name" -o tsv

foreach ($name in ($activeTriggers | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
    Write-Host "Stopping trigger: $name"
    az datafactory trigger stop `
        --factory-name $FactoryName --resource-group $ResourceGroup --name $name | Out-Null
}

# ── Phase 2 — Deploy global parameters ───────────────────────────────────────
Write-Host '── Phase 2: Deploying global parameters ──'
$subId = az account show --query id -o tsv
$globalParamsBody = @{
    properties = @{
        globalParameters = @{
            DWH_DB_Name      = @{ type = 'string'; value = 'css-dwh-prod' }
            PBI_Workspace_ID = @{ type = 'string'; value = $env:PBI_WORKSPACE_ID }
            PBI_Dataset_ID   = @{ type = 'string'; value = $env:PBI_DATASET_ID }
            Environment      = @{ type = 'string'; value = 'Prod' }
        }
    }
}
Write-TempJson $globalParamsBody

az rest `
    --method PATCH `
    --uri "https://management.azure.com/subscriptions/$subId/resourceGroups/$ResourceGroup/providers/Microsoft.DataFactory/factories/${FactoryName}?api-version=2018-06-01" `
    --body "@$tmpFile" | Out-Null

# ── Phase 3 — Deploy resources in dependency order ───────────────────────────
Write-Host '── Phase 3: Deploying linked services ──'
foreach ($file in (Get-ChildItem -Path (Join-Path $AdfPath 'linkedService/*.json') -ErrorAction SilentlyContinue)) {
    $doc   = Get-Content $file.FullName -Raw | ConvertFrom-Json -Depth 100
    $name  = $doc.name
    $props = $doc.properties

    # Strip dev encryptedCredential from all linked services
    if ($null -ne $props.typeProperties) {
        $props.typeProperties.PSObject.Properties.Remove('encryptedCredential')
    }

    # Apply prod overrides
    switch -Wildcard ($name) {
        'AzureFunction_*' {
            $props.typeProperties | Add-Member -NotePropertyName 'functionAppUrl' -NotePropertyValue 'https://func-css-ingest-prd-neu.azurewebsites.net' -Force
            $props.typeProperties.functionKey | Add-Member -NotePropertyName 'secretName' -NotePropertyValue 'prd-func-xero-key' -Force
        }
        'Store_SQL_PC' {
            $props.typeProperties | Add-Member -NotePropertyName 'password' -NotePropertyValue @{
                type  = 'SecureString'
                value = $env:STORE_SQL_PC_PASSWORD
            } -Force
        }
        'Web_SQL' {
            $props.typeProperties | Add-Member -NotePropertyName 'password' -NotePropertyValue @{
                type  = 'SecureString'
                value = $env:WEB_SQL_PASSWORD
            } -Force
        }
        'GoogleBigQuery' {
            $saEmail = ($env:GOOGLE_BIGQUERY_KEY | ConvertFrom-Json).client_email
            $props.typeProperties | Add-Member -NotePropertyName 'serviceAccountEmail' -NotePropertyValue $saEmail -Force
            $props.typeProperties | Add-Member -NotePropertyName 'keyFileContent' -NotePropertyValue @{
                type  = 'SecureString'
                value = $env:GOOGLE_BIGQUERY_KEY
            } -Force
        }
    }

    Write-Host "→ $name"
    Write-TempJson $props
    az datafactory linked-service create `
        --factory-name $FactoryName --resource-group $ResourceGroup `
        --linked-service-name $name --properties "@$tmpFile" | Out-Null
}

Write-Host '── Phase 3: Deploying datasets ──'
foreach ($file in (Get-ChildItem -Path (Join-Path $AdfPath 'dataset/*.json') -ErrorAction SilentlyContinue)) {
    $doc = Get-Content $file.FullName -Raw | ConvertFrom-Json -Depth 100
    Write-Host "→ $($doc.name)"
    Write-TempJson $doc.properties
    az datafactory dataset create `
        --factory-name $FactoryName --resource-group $ResourceGroup `
        --dataset-name $doc.name --properties "@$tmpFile" | Out-Null
}

Write-Host '── Phase 3: Deploying pipelines ──'
foreach ($file in (Get-ChildItem -Path (Join-Path $AdfPath 'pipeline/*.json') -ErrorAction SilentlyContinue)) {
    $doc = Get-Content $file.FullName -Raw | ConvertFrom-Json -Depth 100
    $doc.properties.PSObject.Properties.Remove('lastPublishTime')
    Write-Host "→ $($doc.name)"
    Write-TempJson $doc.properties
    az datafactory pipeline create `
        --factory-name $FactoryName --resource-group $ResourceGroup `
        --name $doc.name --pipeline "@$tmpFile" | Out-Null
}

Write-Host '── Phase 3: Deploying triggers ──'
foreach ($file in (Get-ChildItem -Path (Join-Path $AdfPath 'trigger/*.json') -ErrorAction SilentlyContinue)) {
    $doc = Get-Content $file.FullName -Raw | ConvertFrom-Json -Depth 100
    $doc.properties.PSObject.Properties.Remove('runtimeState')
    Write-Host "→ $($doc.name)"
    Write-TempJson $doc.properties
    az datafactory trigger create `
        --factory-name $FactoryName --resource-group $ResourceGroup `
        --name $doc.name --properties "@$tmpFile" | Out-Null
}

# ── Phase 4 — Remove stale resources from prod ───────────────────────────────
Write-Host '── Phase 4: Cleaning up stale resources ──'
$expectedTriggers       = @(Get-GitResourceNames 'trigger')
$expectedPipelines      = @(Get-GitResourceNames 'pipeline')
$expectedDatasets       = @(Get-GitResourceNames 'dataset')
$expectedLinkedServices = @(Get-GitResourceNames 'linkedService')

Write-Host '── Triggers ──'
$liveTriggers = az datafactory trigger list --factory-name $FactoryName --resource-group $ResourceGroup --query "[].name" -o tsv
foreach ($n in ($liveTriggers | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
    if ($n -notin $expectedTriggers) {
        Write-Host "✕ $n"
        try { az datafactory trigger stop --factory-name $FactoryName --resource-group $ResourceGroup --name $n 2>$null | Out-Null } catch {}
        az datafactory trigger delete --factory-name $FactoryName --resource-group $ResourceGroup --name $n --yes | Out-Null
    }
}

Write-Host '── Pipelines ──'
$livePipelines = az datafactory pipeline list --factory-name $FactoryName --resource-group $ResourceGroup --query "[].name" -o tsv
foreach ($n in ($livePipelines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
    if ($n -notin $expectedPipelines) {
        Write-Host "✕ $n"
        az datafactory pipeline delete --factory-name $FactoryName --resource-group $ResourceGroup --name $n --yes | Out-Null
    }
}

Write-Host '── Datasets ──'
$liveDatasets = az datafactory dataset list --factory-name $FactoryName --resource-group $ResourceGroup --query "[].name" -o tsv
foreach ($n in ($liveDatasets | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
    if ($n -notin $expectedDatasets) {
        Write-Host "✕ $n"
        az datafactory dataset delete --factory-name $FactoryName --resource-group $ResourceGroup --name $n --yes | Out-Null
    }
}

Write-Host '── Linked Services ──'
$liveLinkedServices = az datafactory linked-service list --factory-name $FactoryName --resource-group $ResourceGroup --query "[].name" -o tsv
foreach ($n in ($liveLinkedServices | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
    if ($n -notin $expectedLinkedServices) {
        Write-Host "✕ $n"
        az datafactory linked-service delete --factory-name $FactoryName --resource-group $ResourceGroup --name $n --yes | Out-Null
    }
}

Write-Host '✅ Prod now mirrors git.'

# ── Phase 5 — Re-start triggers ──────────────────────────────────────────────
Write-Host '── Phase 5: Starting triggers ──'
foreach ($file in (Get-ChildItem -Path (Join-Path $AdfPath 'trigger/*.json') -ErrorAction SilentlyContinue)) {
    $doc = Get-Content $file.FullName -Raw | ConvertFrom-Json -Depth 100
    $pipelineCount = @($doc.properties.pipelines).Count
    if ($pipelineCount -eq 0) {
        Write-Host "⏭ Skipping $($doc.name) — no pipeline references (trigger not yet wired up)"
        continue
    }
    Write-Host "▶ $($doc.name)"
    az datafactory trigger start `
        --factory-name $FactoryName --resource-group $ResourceGroup --name $doc.name | Out-Null
}