CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_fct_inventory] @ForceFullLoad = 0;
[marts].[usp_load_fct_inventory]
@ForceFullLoad BIT=0,
@ReprocessDays INT=0 -- > 0: only process the last N days (Test loads, quick reloads); 0 = normal watermark
AS
BEGIN
    -- Daily stock-on-hand snapshots, read by the semantic model as 10 - Inventory.
    -- Incremental: the table only grows by one snapshot a day, so each load replaces the latest loaded snapshot day
    -- (in case it was re-ingested) and adds any newer days. @ForceFullLoad = 1 rebuilds every day.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_fct_inventory';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    DECLARE @from_date AS DATE;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @ForceFullLoad = 1
            BEGIN
                -- Override mode: empty the table and reload every snapshot day
                TRUNCATE TABLE [marts].[fct_inventory];
                SET @from_date = '1900-01-01';
            END
        ELSE
            BEGIN
                -- Standard incremental mode: restart from the latest snapshot day already loaded
                SELECT @from_date = COALESCE (MAX(query_date), '1900-01-01')
                FROM   [marts].[fct_inventory];
                DELETE [marts].[fct_inventory]
                WHERE  query_date >= @from_date;
            END
        -- Reprocess window: when set, only snapshot days in the last N days are (re)loaded.
        -- With @ForceFullLoad = 1 the table is emptied first, so it ends up holding just that window (Test).
        IF @ReprocessDays > 0
            BEGIN
                SET @from_date = DATEADD(day, -@ReprocessDays, CAST(GETDATE() AS DATE));
                DELETE [marts].[fct_inventory]
                WHERE  query_date >= @from_date;
            END
        INSERT INTO [marts].[fct_inventory] (
            [product_key],
            [quantity_on_hand_t1],
            [quantity_on_hand_cara],
            [query_date]
        )
        SELECT [product_key],
               [quantity_on_hand_t1],
               [quantity_on_hand_cara],
               [query_date]
        FROM   [marts].[vw_fct_inventory]
        WHERE  query_date >= @from_date;
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.fct_inventory';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
