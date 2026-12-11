# Power BI — Cycle Superstore Analytics

This directory contains all Power BI assets for the Cycle Superstore analytics platform. All artifacts are maintained in **Power BI Project (PBIP)** and code-first TMDL format for Git version control and CI/CD deployment.

---

## Directory Structure

```text
power_bi/
├── semantic_models/                   ← Shared semantic model projects
│   ├── main/                          ← Core Enterprise Model (production master)
│   └── curated/                       ← Curated Self-Service Model (consumption layer)
├── thin_reports/                      ← Thin report projects (visual layer only)
│   ├── activity/
│   ├── gross_profit/
│   ├── marketing/
│   ├── order_detail/
│   ├── products/
│   ├── reconciliation/
│   ├── service/
│   └── transaction/
├── tabular_editor_scripts/            ← Reusable C# automation scripts for Tabular Editor
│   ├── delete_unreferenced_measures_in_folder.csx
│   ├── disable_implicit_measures.csx
│   ├── export_descriptions_to_json.csx
│   ├── import_descriptions_from_json.csx
│   └── set_pk_and_hide_fk_columns.csx
└── themes/
    └── Enterprise Theme.json          ← Standard styling JSON for report layers
```

---

## Semantic Model Architecture: Two-Tier Strategy

The semantic layer is decoupled into two distinct tiers to separate enterprise reporting rigor from flexible end-user self-service:

```text
[ OneLake Gold Lakehouse / Warehouse ]
                  │
                  ▼ (Direct Lake)
  ┌───────────────────────────────┐
  │     Core Enterprise Model     │  ◄── semantic_models/main/
  └───────────────┬───────────────┘
                  │
     ┌────────────┴────────────┐
     ▼                         ▼ (DirectQuery Proxy)
┌──────────────┐       ┌─────────────────────────────────┐
│ Thin Reports │       │   Curated Self-Service Model    │  ◄── semantic_models/curated/
│  & Auditing  │       └───────────────┬─────────────────┘
└──────────────┘                       │
                  ┌────────────────────┼────────────────────┐
                  ▼                    ▼                    ▼
          [ Power BI Explore ]  [ Analyze in Excel ]  [ Fabric Data Agents ]
```

### 1. Core Enterprise Model (`semantic_models/main/`)
* **Storage Mode:** Direct Lake over Gold Delta Parquet tables.
* **Target Audience:** Internal production reports, thin departmental dashboards, and automated ERP reconciliation testing.
* **Scope:** Full-fidelity master model. Retains engineering sorting prefixes, foreign keys, surrogate keys, ETL run metadata, and specialized measure variations across all historical domains.

### 2. Curated Self-Service Model (`semantic_models/curated/`)
* **Storage Mode:** DirectQuery composite connection querying the Core Model.
* **Target Audience:** Business self-service (`Explore`), finance PivotTables (`Analyze in Excel`), and natural-language querying (`Fabric Data Agents / Copilot`).
* **Scope:** Consumer-facing consumption abstraction. Exposes only certified core business KPIs, applies plain English business labels, and hides all non-business tables and surrogate keys.

### Why the Architecture Is Decoupled
1. **Object Naming:** Strips technical prefixes (e.g., `10_Fact_Sales` becomes `Sales`) so non-technical users can navigate fields intuitively.
2. **Catalog Governance:** Narrows a wide, complex measure catalog down to certified, non-duplicative business metrics.
3. **Encapsulation:** Completely hides technical staging artifacts, surrogate joins, and ETL audit flags to eliminate invalid joins and self-service miscalculations.

---

## Metadata & Description Synchronization

Connecting via DirectQuery composite mode generates proxy tables (`EntitySource`), which drops all upstream table, column, and measure descriptions. 

Because **Fabric Data Agents and Copilot require rich descriptions** to interpret user prompts and avoid hallucinating metrics, descriptions are synchronized using a lightweight file bridge in Tabular Editor 2:

1. **Export from Core (`export_descriptions_to_json.csx`):** Run in Tabular Editor against the Core Model to serialize all entity and measure descriptions into an intermediate dictionary file (`fabric_descriptions.json`).
2. **Import into Curated (`import_descriptions_from_json.csx`):** Run in Tabular Editor against the Curated Model. The script reads the JSON file, automatically matches table names even when numeric prefixes have been stripped (e.g., matching `10_Sales` to `Sales`), and stamps the descriptions directly onto the proxy tables, columns, and measures.
3. **Save to Workspace:** Commit changes back to the curated model via **Ctrl + S** or Git.

---

## Enterprise SEM 2 — Core Production Model

**Path:** `semantic_models/main/`

The Core Enterprise Base is the master data source for all reporting pipelines. Downstream models selectively pull domains and measure folders using the ALM Toolkit or TMDL synchronization.

### Connection
* **Server:** `css-sql-prd-neu.database.windows.net`
* **Compatibility Level:** 1702
* **Data From Parameter:** Controls earliest loaded date window (Default: `2024-01-01`)

---

## Table Numbering Convention

Every table in the core model carries a two-digit prefix controlling sort order in the field list and defining architectural scope.

### 00 — Measures Table

| # | Table | Purpose |
| :--- | :--- | :--- |
| **00** | Measures | Hosts all DAX measures; contains a single hidden `Placeholder` column. Zero visible data columns. |

### 01 – 19 — Fact Tables

| # | Table | Description |
| :--- | :--- | :--- |
| 01 | Order Invoices | Merchandise invoices placed through the order channel |
| 02 | Till Invoices | Merchandise invoices placed at the till (POS) |
| 03 | Service Invoices | Workshop and repair service invoices |
| 04 | Used Bikes | Used-bike consignment sales (memo-based) |
| 05 | Order Credits | Credit notes issued against order invoices |
| 06 | Till Credits | Credit notes issued against till invoices |
| 07 | Service Credits | Credit notes issued against service invoices |
| 08 | Sales Orders | Open and pending merchandise orders (order pipeline) |
| 09 | Service Orders | Open and pending workshop repair orders |
| 10 | Inventory | Daily stock-on-hand snapshots across facilities |
| 11 | Emails | Customer-linked Exchange email operational logs |
| 12 | Purchase Orders | Inbound supplier purchase orders |

*Numbers 13 – 19 are reserved for future transaction domains.*

### 41 – 49 — Dimension Tables

| # | Table | Description |
| :--- | :--- | :--- |
| 41 | Date | DAX calendar dimension (`dataCategory: Time`) |
| 42 | Stock | Core item master dimension (brand, SKU, product hierarchy) |
| 44 | Employee | Staff dimension (sales associates, mechanics, management) |
| 45 | Order Channel | Classification dimension for sales and intake channels |
| 46 | Time | DAX minute-granularity intraday dimension |

*Numbers 43, 47 – 49 are reserved for future dimensions (e.g., Facility/Branch).*

### 51 – 59 — Disconnected / Selector / Bridge Tables

| # | Table | Type | Purpose |
| :--- | :--- | :--- | :--- |
| 51 | Metric Selection | Field parameter | Dynamic measure toggling inside analytical visuals |
| 52 | Link Mode | DAX calculated | VPN versus internal network resource URL routing |
| 53 | Customer | Import (SQL) | High-cardinality customer attribute dimension |
| 53 | Product Status Selector | DAX calculated | Active, Discontinued, and Clearance state slicers |
| 54 | Order Factor | DAX calculated | What-if procurement parameter (0.20 – 1.50) |
| 55 | Used Bikes Invoices Toggle | DAX calculated | Scoped toggle to include/exclude consignment totals |
| 56 | Brand Bridge | DAX calculated | Bi-directional cross-filtering bridge for brands |
| 56 | Model Year Bridge | DAX calculated | Cross-filter bridge for product release cycles |

### 98 – 99 — Metadata & Tracking

| # | Table | Purpose |
| :--- | :--- | :--- |
| 98 | Refreshes | Tracks partition refresh runtimes and pipeline ingestion status |
| 99 | Data From | Surfaces runtime boundaries and partition watermarks for DAX |

**Rule:** Always take the next sequential number in the target range. Never recycle retired IDs.

---

## Measures Display Folder Convention

All DAX logic resides on `'00 - Measures'`. Folders are organized into numbered prefixes ensuring fixed sort hierarchy and clear downstream promotion paths.

### Zone 1 — Core Business Domains (01 – 19)

Shared across all production models. Each domain follows an internal structural hierarchy:

```text
XX - Domain Name
├── 1 - Base               ← Raw aggregations (SUM/COUNT) over isolated facts
│   ├── Split Facts        ← Granular per-fact metrics
│   │   ├── Order Invoices
│   │   ├── Till Invoices
│   │   ├── Order Credits
│   │   └── Till Credits
│   └── Consolidated       ← Combined cross-fact aggregations
│       ├── Invoices       ← e.g., Order + Till Invoices
│       └── Credits        ← e.g., Order + Till Credits
├── 2 - Standard           ← Business KPIs derived from base measures
│   ├── Invoice            ← Transaction sizes, counts, and lines
│   ├── Credit             ← Return rates, adjustments
│   ├── Net                ← Invoices net of credit notes
│   └── Key Measures       ← High-priority KPIs for executive reporting
└── 3 - Time Intelligence  ← YTD, QTD, PY, and Period-over-Period patterns
```

**Active Domains:**

| # | Folder | Scope |
| :--- | :--- | :--- |
| 01 | Sales | Merchandise trade: gross revenue, refunds, discounts, net sales |
| 02 | Service | Workshop billings: labor charges, replacement parts, repair margins |
| 03 | Enterprise | Blended company financials (Consolidated Sales + Workshop totals) |
| 04 | Orders | Unfulfilled pipeline (sales orders and active service tickets) |
| 05 | Inventory | Stock value, on-hand units, turnover, and run-rate metrics |
| 06 | Marketing | Attribution data and advertising spend efficiency |
| 07 | Used Bikes Memo | Consignment inventory tracking and trade-in balances |

*Numbers 08 – 19 are reserved for upcoming domains.*

### Zone 2 — System Folders (20 – 39)

| # | Folder | Purpose |
| :--- | :--- | :--- |
| 20 | Utilities/Hidden | Cross-domain helpers: URL construction, conditional formatting flags (`Show Value For Dates`), date labels. Kept hidden via `isHidden = true`. |
| 30 | Saved/Pending | Experimental logic, sandbox DAX measures, and unassigned patterns. Excluded from production promotion. |

### Zone 3 — Report-Specific Folders (71 – 89)

Retained within the Core Enterprise Model but promoted only to specific downstream report projects:

| # | Folder | Target Project | Contents |
| :--- | :--- | :--- | :--- |
| 71 | Gross Profit Report | `thin_reports/gross_profit/` | `Base`, `Formatted`, `Other`, `YTD CY`, `YTD LY`, `YTD Change`, `YTD Change %` |
| 72 | Order Planner Measures | `thin_reports/order_detail/` | `Base`, `Derived`, `StockQty` |
| 73 | Activity Report | `thin_reports/activity/` | Flat operational summary measures |
| 74 | Service Report | `thin_reports/service/` | Workshop utilization and technician efficiency metrics |
| 76 | Validation Report | `thin_reports/reconciliation/` | ERP vs. Data Platform reconciliation audits |

### Measure Naming Standards

| Layer | Standard Pattern | Production Example |
| :--- | :--- | :--- |
| Base (Split Facts) | `{Fact Table Name} {Aggregation}` | `Order Invoices Amount`, `Till Credits VAT` |
| Base (Consolidated) | `{Domain} {Aggregation Type} {Metric}` | `Sales Gross Invoices Amount` |
| Standard (Derived) | `{Domain} {KPI Name}` | `Sales Average Invoice Amount` |
| Time Intelligence | `{Metric} {TI Suffix}` | `Gross Sales YTD`, `Gross Sales YOY %` |

---

## Tabular Editor Scripts

C# automation scripts stored in `tabular_editor_scripts/` for bulk model operations:

| Script File | Purpose |
| :--- | :--- |
| `export_descriptions_to_json.csx` | Serializes all table, column, and measure descriptions from the Core Model into a localized JSON dictionary. |
| `import_descriptions_from_json.csx` | Maps and stamps exported descriptions onto Curated Model proxy entities, handling stripped prefixes. |
| `delete_unreferenced_measures_in_folder.csx` | Scans a target folder and removes orphaned measures unreferenced by downstream DAX or visuals. |
| `disable_implicit_measures.csx` | Enforces explicit modeling by setting `SummarizeBy = None` across all table columns. |
| `set_pk_and_hide_fk_columns.csx` | Designates primary key columns and flags all foreign key relationship attributes as hidden. |

---

## Themes & Visual Governance

* **Theme File:** `themes/Enterprise Theme.json`
* **Application Scope:** Power BI themes apply strictly to report layers (`report.json`), as semantic models do not store visual formatting schemas.
* **Standards:** All thin report projects load `Enterprise Theme.json` to enforce standard institutional hex palettes, typographies, and visual padding across environments. Ad-hoc exploration through the Curated Model inherits global tenant styles or uses pre-configured template reports.