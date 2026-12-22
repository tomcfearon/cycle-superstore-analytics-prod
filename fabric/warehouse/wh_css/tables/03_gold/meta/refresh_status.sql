-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
-- Snapshot of meta.vw_refresh_status, taken at the end of every marts load (semantic model table 98 - Refreshes).
CREATE TABLE [marts].[refresh_status] (
    [table_name]        VARCHAR (200) NOT NULL,
    [layer_name]        VARCHAR (50)  NULL,
    [refresh]           INT           NULL, -- number of logged loads
    [last_refresh_date] DATE          NULL,
    [last_refresh_utc]  DATETIME2 (3) NULL
);
GO
