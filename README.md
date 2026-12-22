# Cycle Superstore Analytics Platform

**A production Microsoft Fabric data platform for an omnichannel bicycle retailer and wholesale distributor.**
It ingests six operational systems into a Lakehouse, transforms them through a medallion warehouse in T-SQL, and serves a single Direct Lake semantic model to Power BI and Excel, released through Azure DevOps from Dev to Test to Prod.

![Microsoft Fabric](https://img.shields.io/badge/Microsoft%20Fabric-Lakehouse%20%7C%20Warehouse-0F766E)
![T-SQL](https://img.shields.io/badge/T--SQL-DACPAC-CC2927)
![Power BI](https://img.shields.io/badge/Power%20BI-Direct%20Lake%20%7C%20TMDL-F2C811)
![Azure DevOps](https://img.shields.io/badge/Azure%20DevOps-CI%2FCD-0078D7)

[Portfolio](https://fearondata.com) · Lineage visualizer (on the portfolio site) · [Architecture evolution](docs/architecture_evolution.md)

---

## At a glance

| | |
|---|---|
| **Sources** | ERP (SQL Server, on-premises), e-commerce database (SQL Server), Google Ads & Merchant Center (BigQuery), Xero (REST API), Bizimply payroll (CSV), Microsoft 365 mail (Graph) |
| **Bronze** | Lakehouse `lh_bronze`: Delta tables in one schema per source |
| **Warehouse** | `wh_css`: 46 silver views, 57 intermediate views, 32 gold tables, 42 stored procedures |
| **Semantic model** | `CSS_Enterprise_Base_2`: Direct Lake on OneLake, 30 tables, 92 relationships, 491 measures |
| **Environments** | Dev → Test → Prod workspaces, released automatically on merge |
| **Lineage** | 221 objects traced end to end, from source table to semantic model table |

---

## Architecture

```mermaid
flowchart LR
    subgraph SRC[Operational sources]
        ERP[(ERP<br/>SQL Server)]
        WEB[(E-commerce<br/>SQL Server)]
        GGL[(Google Ads &<br/>Merchant Center)]
        XERO[(Xero API)]
        PAY[(Bizimply<br/>payroll CSV)]
        MAIL[(Microsoft 365<br/>mail)]
    end

    subgraph FAB[Microsoft Fabric]
        PIPE[Data pipelines &<br/>Python notebook]
        subgraph LH[Lakehouse · lh_bronze]
            BRZ[Bronze<br/>raw Delta tables]
        end
        subgraph WH[Warehouse · wh_css]
            SLV[Silver<br/>stg views]
            INT[Intermediate<br/>int views & tables]
            GLD[Gold<br/>marts star schema]
        end
        SM[Semantic model<br/>Direct Lake]
    end

    BI[Power BI reports<br/>& Excel PivotTables]

    ERP & WEB & GGL & XERO & PAY & MAIL --> PIPE --> BRZ --> SLV --> INT --> GLD --> SM --> BI
```

```mermaid
flowchart LR
    DEV[fabric-dev branch<br/>CSS-Data-Dev] -- PR merge --> MAIN[fabric-main]
    MAIN --> TEST[Test stage<br/>deploy items · DACPAC · load marts]
    TEST -- all steps pass --> PROD[Prod stage<br/>deploy items · DACPAC · deploy model]
```

---

## Repository map

| Path | Contents |
|---|---|
| [`fabric/data/ingestion`](fabric/data/ingestion) | One metadata-driven pipeline per source, the Xero notebook, daily inventory and price snapshots |
| [`fabric/data/transformation`](fabric/data/transformation) | `pl_load_marts` (all intermediate and mart loaders) and `pl_load_int_web` |
| [`fabric/data/orchestration`](fabric/data/orchestration) | Daily, weekly and snapshot schedules that chain ingestion and transformation |
| [`fabric/data/vl_css.VariableLibrary`](fabric/data/vl_css.VariableLibrary) | Per-environment warehouse connection values |
| [`fabric/warehouse/wh_css`](fabric/warehouse/wh_css) | The warehouse SQL project (`.sqlproj` → DACPAC): tables, views, procedures, seed scripts |
| [`fabric/warehouse/lh_bronze_schema`](fabric/warehouse/lh_bronze_schema) | Reference definitions of the bronze tables, so the warehouse project can build against them |
| [`fabric/reporting/CSS_Enterprise_Base_2.SemanticModel`](fabric/reporting/CSS_Enterprise_Base_2.SemanticModel) | The enterprise semantic model in TMDL |
| [`.azure-pipelines`](.azure-pipelines) | Release pipeline (`release-fabric.yml`), Dev warehouse publish on every push (`deploy-wh-fabric.yml`), on-demand cloud build (`build-dwh-dev.yml`) |
| [`data_platform/ops`](data_platform/ops) | The PowerShell release helpers the pipelines call: stage deploys, DACPAC publish, loader reloads, pipeline runs, model rebind |
| [`data_platform/sources`](data_platform/sources) | Objects deployed on the source systems (ERP snapshot views) |
| [`docs`](docs) | Lineage context and architecture evolution |

---

## How it works

### Ingestion: metadata-driven and incremental
- Every source table is a row in `meta.source_table_config`: source, target, key columns, watermark column, and whether it loads incrementally. Adding a table means adding a row, not building a pipeline.
- Incremental tables are **upserted** on their key, filtered by a watermark taken from `meta.refresh_log`. The source only ever serves rows changed since the last run, which protects live ERP performance.
- Google tables reload a rolling window (4 days for Merchant Center, 30 days for Ads, to catch late conversions) instead of a full weekly reload.
- Inventory and price levels have no history in the ERP, so they are captured as **daily snapshots**.
- Xero is loaded by a **plain Python notebook** (`deltalake` / `pyarrow`) rather than Spark. On a small capacity this costs a fraction of a Spark session.
- `force_full_load` on any pipeline rebuilds from source.

### Transformation: medallion warehouse in T-SQL
- **Silver (`stg`)** views clean and rename the raw columns, and convert the collation of text from the case-sensitive Lakehouse to the case-insensitive warehouse.
- **Intermediate (`int`)** holds all reusable business logic: product-key normalisation, transaction classification, the consolidated product dimension.
- **Gold (`marts`)** is a Kimball star schema of physical tables, loaded by stored procedures. Mart views are thin pass-throughs; logic never lives there.
- Fact loaders are **incremental** with a watermark, guard against duplicate keys (the load fails and rolls back), and log every refresh. `@ReprocessDays` reprocesses a recent window without a full rebuild.
- Periodic snapshot facts (`fct_inventory`) and point-in-time pricing support stock ageing and margin over time.

### Semantic model: Direct Lake on OneLake
- One model over the gold tables: no Import refresh, no Power Query, no duplicated logic.
- Every model table reads one `marts` table. Role-playing dimensions (Order Date, Engineer) get their own copy tables, as Direct Lake requires.
- Calculated columns live in the warehouse, not in DAX, so every consumer sees the same values.
- Friendly business names are kept in the model; the warehouse stays `snake_case`.
- Measures are organised by display folder: shared business measures in folders `01`–`10`, and measures specific to one report in folders `51` and up.
- Reports are thin reports that live-connect to this model and are published separately, so they aren't part of this repository. Screenshots are on the [portfolio](https://fearondata.com).

---

## Environments and release

| Workspace | Holds |
|---|---|
| `CSS-Data-Dev` / `-Test` / `-Prod` | Pipelines, notebook, `lh_bronze`, `wh_css` |
| `CSS-Reporting-Dev` / `-Prod` | The semantic model and reports: report builders get Build permission without seeing the data engineering items |

**Flow:** develop on `fabric-dev` (synced to the Dev workspaces) → pull request into `fabric-main` → [`release-fabric.yml`](.azure-pipelines/release-fabric.yml) runs automatically:

1. **Test:** deploy items Dev → Test (Fabric deployment pipeline API), publish the warehouse DACPAC, run `pl_load_marts`.
2. **Prod**, only if every Test step passed: deploy items Test → Prod, publish the DACPAC, deploy the semantic model, and repoint it at the Prod warehouse.

**Test load options** are chosen in the PR title, so no one edits the pipeline:
- *(default)* reload the last 365 days
- `[skip test load]`
- `[full test load]`
- `[reload: marts.usp_load_dim_product]`: force-reload named loaders in Test and Prod after a column change

**Why the warehouse is deployed only by DACPAC:** the warehouse views read the Lakehouse through its SQL endpoint, and Microsoft documents warehouse-to-SQL-endpoint dependencies as unsupported in Git integration and deployment pipelines. So the SQL project is validated at build time and published as a state-based diff, while the deployment pipelines move every other item and never touch the warehouse.

**Test without duplicate ingestion:** Test's Lakehouse reads Dev's bronze through **schema shortcuts**, so Test verifies the DACPAC and every loader on real data without loading anything twice.

---

## Getting started

### Prerequisites
- A Fabric capacity and three data workspaces plus two reporting workspaces, paired in two deployment pipelines.
- An on-premises data gateway for the ERP and web databases, and connections for Google BigQuery, Xero (via Key Vault), Blob storage and Microsoft Graph.
- Azure DevOps with two workload-identity service connections (Dev, Prod), each allowed to call Fabric APIs and to use the connections above.
- Locally: .NET SDK 8+, to build the warehouse project.

### Build the warehouse locally
```bash
dotnet build fabric/warehouse/wh_css/wh_css.sqlproj
```
This produces `wh_css.dacpac` and validates every view and procedure against the bronze reference schema.

### Stand up an environment
1. Create the warehouse `wh_css` **case-insensitive** (`Latin1_General_100_CI_AS_KS_WS_SC_UTF8`; this cannot be changed later) and the Lakehouse `lh_bronze` with schemas enabled.
2. Deploy the Fabric items through the deployment pipeline (never the warehouse, which comes from the DACPAC).
3. Set the environment's value set as active in `vl_css`.
4. Publish the DACPAC. Its pre- and post-deployment scripts seed `meta.source_table_config`.
5. Run each ingestion pipeline once with `force_full_load = true`, then `pl_load_marts` with `force_full_load = true`.
6. Bind the semantic model to a fixed-identity cloud connection and refresh it.

From then on, the orchestration pipelines run on schedule and every merge to `fabric-main` releases.

---

## Engineering standards
- Strict layering: `raw` → `stg` → `int` → `marts`; joins never touch raw tables, and logic never lives in mart views.
- One SQL object per file, explicit column lists, no `SELECT *`.
- Columns ending in `_key` are always integers; fact tables hold keys and measures only.
- Every loader runs in a transaction, rolls back on error, and logs its refresh.
- Incremental by default: anything that can be watermarked is.
- Fix data problems as close to the source as possible.

## Design decisions
- **Lakehouse for bronze, Warehouse for silver and gold.** Pipelines land Delta natively; transformations stay in T-SQL, which the team can maintain and deploy as a DACPAC.
- **Direct Lake on OneLake** instead of Import: no scheduled model refresh, and calculated tables can still read model data.
- **Metadata-driven ingestion** over one pipeline per table: new tables are configuration, not development.
- **Plain Python over Spark** wherever Spark is not needed: the platform runs on a small capacity, so compute cost is a design constraint.
- **Separate reporting workspaces**, so self-service users get the model without access to pipelines or the warehouse.

## Roadmap
- Row- and object-level security roles in the semantic model
- Failure alerting on pipelines and capacity
- Automated ERP reconciliation suite
- Fabric Data Agent over the semantic model

---

Migrated from an initial Azure PaaS stack: see [Architecture evolution](docs/architecture_evolution.md) for the technical and cost trade-offs.

**Tom Fearon**, Data Engineer · [fearondata.com](https://fearondata.com)
