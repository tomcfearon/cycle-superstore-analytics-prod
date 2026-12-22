CREATE VIEW [meta].[vw_refresh_status]
AS
-- Last refresh per table for the report "Last Refreshed" cards (moved from the retired dbo.[98 - Refreshes] semantic view).
-- Loaded into marts.refresh_status at the end of every marts load, so the model shows the state it was loaded from.
SELECT rm.table_name,
       rm.layer_name,
       rm.refresh,
       CAST (CASE
                 -- Reported CCData freshness is clamped to the effective source-vs-warehouse cutoff
                 -- (the inventory snapshot runs on its own schedule, so it keeps its own time)
                 WHEN rm.layer_name = 'raw_ccdata' AND rm.table_name <> 'raw_ccdata.inventory'
                 THEN er.effective_last_refresh_utc
                 ELSE rm.last_refresh_utc
             END AS DATE) AS last_refresh_date,
       CASE
           -- Keep the refresh cards aligned with the date dimension's current-period logic
           WHEN rm.layer_name = 'raw_ccdata' AND rm.table_name <> 'raw_ccdata.inventory'
           THEN er.effective_last_refresh_utc
           ELSE rm.last_refresh_utc
       END AS last_refresh_utc
FROM   [meta].[vw_refresh_metadata] AS rm
       CROSS JOIN
       [dbo].[vw_ccdata_effective_refresh] AS er;
