CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_dim_service_type];
[marts].[usp_load_dim_service_type]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Service type dimension (6 fixed rows), read by the semantic model as 50 - Service Type.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_dim_service_type';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[dim_service_type];
        INSERT INTO [marts].[dim_service_type] (
            [service_type_key],
            [service_category],
            [sort_order]
        )
        SELECT [service_type_key],
               [service_category],
               [sort_order]
        FROM   [marts].[vw_dim_service_type];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.dim_service_type';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
