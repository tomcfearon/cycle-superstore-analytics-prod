-- Pre-deployment entry point: sqlpackage runs this before applying schema changes on every DACPAC publish of wh_css.
-- Seeds the ingestion config first, so the ingestion pipelines can load lh_bronze even while views over an empty
-- lh_bronze still make the rest of the publish fail. Each included script must be idempotent and guard against
-- its table not existing yet (first publish to a new warehouse).

:r ..\post_deployment\seed_source_table_config.sql
