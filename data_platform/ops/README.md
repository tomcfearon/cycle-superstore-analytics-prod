# Release helpers

PowerShell scripts called by [`release-fabric.yml`](../../.azure-pipelines/release-fabric.yml) and [`deploy-wh-fabric.yml`](../../.azure-pipelines/deploy-wh-fabric.yml). Each one runs inside an `AzureCLI@2` task and authenticates as the service connection's workload identity, so there are no secrets in the pipeline.

| Script | Used by | What it does |
|---|---|---|
| [`deploy-fabric-stage.ps1`](deploy-fabric-stage.ps1) | Release: Test and Prod | Deploys every item from one deployment-pipeline stage to the next through the Fabric REST API, leaving out the warehouse, the lakehouse and one-off notebooks. Waits for the operation and fails the stage on error. |
| [`deploy-wh-fabric.ps1`](deploy-wh-fabric.ps1) | Release, Dev publish | Builds the warehouse DACPAC and publishes it to the stage's SQL endpoint with SqlPackage, using the pipeline's Entra token. |
| [`invoke-wh-procedures.ps1`](invoke-wh-procedures.ps1) | Release: `[reload: …]` | Runs the loader procedures named in the PR title with `@ForceFullLoad = 1`, then refreshes the freshness tables. Accepts only `int`/`marts` `usp_load_*` procedures. |
| [`run-fabric-pipeline.ps1`](run-fabric-pipeline.ps1) | Release: Test | Starts a Fabric pipeline (for example `pl_load_marts`) with parameters and waits for it to finish. |
| [`rebind-direct-lake-model.ps1`](rebind-direct-lake-model.ps1) | Release: Prod | Direct Lake on OneLake needs a literal warehouse address, so after the model is deployed to Prod this rewrites its address from the Dev warehouse to the Prod warehouse. |
