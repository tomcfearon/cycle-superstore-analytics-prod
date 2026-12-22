CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_dim_order_time];
[marts].[usp_load_dim_order_time]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Time-of-day dimension (86,400 fixed rows), read by the semantic model as 46 - Order Time.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_dim_order_time';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[dim_order_time];
        INSERT INTO [marts].[dim_order_time] (
            [second_of_day],
            [hour_number],
            [minute_of_hour],
            [second_of_minute],
            [time],
            [hour],
            [store_hours_category],
            [store_hours_sort]
        )
        SELECT [second_of_day],
               [hour_number],
               [minute_of_hour],
               [second_of_minute],
               [time],
               [hour],
               [store_hours_category],
               [store_hours_sort]
        FROM   [marts].[vw_dim_order_time];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.dim_order_time';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
