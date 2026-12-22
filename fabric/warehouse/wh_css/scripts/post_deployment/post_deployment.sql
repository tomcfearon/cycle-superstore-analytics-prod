-- Post-deployment entry point: sqlpackage runs this after every DACPAC publish of wh_css.
-- Each included script must be idempotent (safe to run on every publish, in every environment).

:r .\seed_source_table_config.sql
