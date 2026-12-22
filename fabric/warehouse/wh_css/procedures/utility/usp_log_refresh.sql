CREATE
-- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [meta].[usp_log_refresh];
PROCEDURE [meta].[usp_log_refresh]
    @table_name VARCHAR(200)
    , @refresh_time_utc DATETIME2(7) = NULL -- optional override for backfills and replays
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @table_name_trimmed VARCHAR(200) = LOWER(LTRIM(RTRIM(@table_name)));
    DECLARE @dot_pos INT = CHARINDEX('.', @table_name_trimmed);
    DECLARE @layer_name VARCHAR(50);
    DECLARE @effective_refresh_time_utc DATETIME2(7) = COALESCE(@refresh_time_utc, SYSUTCDATETIME()); -- default to now

    IF @table_name_trimmed IS NULL OR @table_name_trimmed = ''
    BEGIN
        RAISERROR('meta.usp_log_refresh requires @table_name.', 16, 1); -- reject missing input
        RETURN;
    END;

    IF @dot_pos > 1
    BEGIN
        SET @layer_name = LEFT(@table_name_trimmed, @dot_pos - 1);
    END
    ELSE
    BEGIN
        -- For ADF/raw loads where callers may pass only table name.
        SET @layer_name = 'raw';
    END;

    -- Append-only: one row per load. Fabric would conflict on concurrent UPDATEs of a shared row.
    INSERT INTO [meta].[refresh_log] (table_name, layer_name, refresh_utc)
    VALUES (@table_name_trimmed, @layer_name, @effective_refresh_time_utc);
END;
