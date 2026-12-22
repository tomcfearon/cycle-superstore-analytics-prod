# Architecture evolution

How the platform reached its current shape, and the trade-off behind each step.

| Stage | Problem | Decision | Trade-off |
|---|---|---|---|
| **1. Power BI and M** | Reporting started inside Power BI, with transformations written in Power Query (M). | Prototype the dimensional model in M against the ERP database. | Fast to start, but query folding broke down as logic grew: slow refreshes, load on the source, and no version control. |
| **2. SQL views (ROLAP)** | Transformation logic needed performance and version control. | Move the logic out of M into T-SQL views queried directly by Power BI. | Logic lived in Git, but heavy queries now ran on the live ERP database during trading hours. |
| **3. Azure SQL serverless** | More sources were needed (web, Google, Xero, payroll, mail), without touching transactional workloads. | A dedicated Azure SQL warehouse loaded by Azure Data Factory. | Analytics fully decoupled from the ERP; auto-pause kept compute under €10 a month. Orchestration and deployment were still custom-built. |
| **4. Dev, Test and CI/CD** | Changing a production-only database became risky. | Separate Dev and Test databases, an SSDT project deployed by DACPAC, and CI/CD gates on every pull request. | Schema changes became reviewable and repeatable. Semantic models were still published by hand. |
| **5. Fabric for the semantic layer** | Models had no ALM: no deployment path, no environment separation. | Move the semantic model to Fabric, with deployment pipelines and source control in TMDL. | Model releases joined the same Dev → Test → Prod process as the warehouse. |
| **6. Fabric for everything** | Two platforms meant two sets of pipelines, security and deployment scripts. | Consolidate ingestion, Lakehouse, Warehouse and model in Fabric, with a single Direct Lake model. | One platform and one release pipeline. Requires capacity planning, since everything shares one Fabric capacity. |
