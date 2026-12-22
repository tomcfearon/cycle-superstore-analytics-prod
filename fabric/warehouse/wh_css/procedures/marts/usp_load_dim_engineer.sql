CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_dim_engineer];
[marts].[usp_load_dim_engineer]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Role-playing employee dimension, read by the semantic model as 48 - Engineer (Direct Lake needs its own table).
    -- Copies marts.dim_employee as loaded, so both roles always hold identical rows: run it right after usp_load_dim_employee.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_dim_engineer';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[dim_engineer];
        INSERT INTO [marts].[dim_engineer] (
            [employee_key],
            [customer_code],
            [employee_name],
            [is_active],
            [is_engineer],
            [start_date],
            [bonus],
            [bonus_from_collections],
            [employee_reference_number],
            [main_position]
        )
        SELECT [employee_key],
               [customer_code],
               [employee_name],
               [is_active],
               [is_engineer],
               [start_date],
               [bonus],
               [bonus_from_collections],
               [employee_reference_number],
               [main_position]
        FROM   [marts].[dim_employee];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.dim_engineer';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
