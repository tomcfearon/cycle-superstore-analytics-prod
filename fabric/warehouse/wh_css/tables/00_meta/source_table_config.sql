-- One row per source table the ingestion pipelines copy into lh_bronze.
-- Replaces the ADF TableConfig JSON parameter. Rows are maintained in
-- scripts/post_deployment/seed_source_table_config.sql and applied on every DACPAC publish.
CREATE TABLE [meta].[source_table_config] (
    [source_system]    VARCHAR(50)   NOT NULL, -- which pipeline reads the row: erp, web, ...
    [source_schema]    VARCHAR(128)  NOT NULL, -- schema in the source database (usually dbo)
    [source_table]     VARCHAR(128)  NOT NULL, -- table name in the source database
    [target_schema]    VARCHAR(128)  NOT NULL, -- lh_bronze schema, e.g. raw_ccdata
    [target_table]     VARCHAR(128)  NOT NULL, -- lh_bronze table name (kept identical to the source name)
    [is_incremental]   BIT           NOT NULL, -- 1 = upsert rows changed since the last load; 0 = always full overwrite
    [primary_key]      VARCHAR(400)  NULL,     -- comma-separated upsert key columns; required when is_incremental = 1
    [watermark_column] VARCHAR(128)  NULL,     -- column compared with the last refresh time; may be alias-qualified (h.col) when source_query joins
    [source_query]     VARCHAR(4000) NULL,     -- optional SELECT with no WHERE clause, for joins; NULL = SELECT * FROM source table
    [is_enabled]       BIT           NOT NULL  -- 0 = skip the table without deleting its config row
);
