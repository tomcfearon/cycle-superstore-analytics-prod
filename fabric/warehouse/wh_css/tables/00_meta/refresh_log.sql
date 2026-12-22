-- Append-only refresh log. Fabric has no row locks, so parallel loaders UPDATE/MERGE-ing one
-- shared row per table would conflict and roll back; inserts never conflict.
-- Read it through [meta].[vw_refresh_metadata], which returns the old one-row-per-table shape.
CREATE TABLE [meta].[refresh_log] (
    [table_name]  VARCHAR(200) NOT NULL, -- schema.table, lower case (e.g. marts.fct_sales_orders)
    [layer_name]  VARCHAR(50)  NOT NULL, -- schema prefix of table_name, or 'raw' when none given
    [refresh_utc] DATETIME2(3) NOT NULL  -- when the load happened
);
GO
