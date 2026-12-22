CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_dim_employee];
[marts].[usp_load_dim_employee]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_dim_employee';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE [marts].[dim_employee];
        INSERT INTO [marts].[dim_employee] (
            employee_key,
            customer_code,
            employee_name,
            is_active,
            is_engineer,
            start_date,
            bonus,
            bonus_from_collections,
            employee_reference_number,
            main_position
        )
        SELECT employee_key,
               customer_code,
               employee_name,
               is_active,
               is_engineer,
               start_date,
               bonus,
               bonus_from_collections,
               employee_reference_number,
               main_position -- shown on the model's Employee and Engineer tables
        FROM   [marts].[vw_dim_employee];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.dim_employee';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END