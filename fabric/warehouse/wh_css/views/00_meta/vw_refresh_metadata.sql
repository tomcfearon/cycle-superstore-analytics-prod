CREATE VIEW [meta].[vw_refresh_metadata]
AS
-- One row per table, same shape as the old meta.refresh_metadata table:
-- refresh = number of logged loads, last_refresh_utc = latest load.
SELECT table_name,
       MAX(layer_name)  AS layer_name,
       COUNT(*)         AS refresh,
       MAX(refresh_utc) AS last_refresh_utc
FROM   [meta].[refresh_log]
GROUP BY table_name;
