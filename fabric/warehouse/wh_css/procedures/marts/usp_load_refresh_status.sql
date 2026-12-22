CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_refresh_status];
[marts].[usp_load_refresh_status]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Refresh times for the report cards, read by the semantic model as 98 - Refreshes. Runs last in pl_load_marts.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_refresh_status';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[refresh_status];
        INSERT INTO [marts].[refresh_status] (
            [table_name],
            [layer_name],
            [refresh],
            [last_refresh_date],
            [last_refresh_utc]
        )
        SELECT [table_name],
               [layer_name],
               [refresh],
               [last_refresh_date],
               [last_refresh_utc]
        FROM   [meta].[vw_refresh_status];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.refresh_status';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
