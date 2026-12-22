# Warehouse lineage

An interactive lineage map of the whole platform is published on the portfolio site: [fearondata.com](https://fearondata.com).

- **Generated, not drawn.** The map is built from the warehouse's own dependency metadata (`sys.sql_expression_dependencies`, exposed through `meta.vw_warehouse_lineage`), plus the semantic model's table definitions. It is always in step with what is deployed.
- **End to end.** It covers 221 objects across five layers: Bronze (Lakehouse) → Silver → Intermediate → Gold (Warehouse) → Semantic model (Direct Lake).
- **Explorable.** Click any object to highlight everything upstream and downstream of it, and open its SQL file in this repository.

The same lineage is kept in text form in [`docs/warehouse_lineage_context.mmd`](../../docs/warehouse_lineage_context.mmd).
