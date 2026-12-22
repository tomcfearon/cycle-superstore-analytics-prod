CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_dim_order_date];
[marts].[usp_load_dim_order_date]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Role-playing date dimension, read by the semantic model as 49 - Order Date (Direct Lake needs its own table).
    -- Copies marts.dim_date as loaded, so both roles always hold identical rows: run it right after usp_load_dim_date.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_dim_order_date';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[dim_order_date];
        INSERT INTO [marts].[dim_order_date] (
            [date],
            [date_number],
            [year],
            [quarter_number],
            [quarter],
            [day_of_quarter_number],
            [year_quarter_number],
            [year_quarter],
            [week_number],
            [week],
            [year_week_number],
            [year_week],
            [month_number],
            [month],
            [day_of_month_number],
            [year_month_number],
            [year_month],
            [start_of_month],
            [end_of_month],
            [month_in_quarter_number],
            [day_of_week_number],
            [day_of_year_number],
            [day_of_week],
            [weekday_number],
            [is_working_day],
            [irish_seasons],
            [is_completed_day],
            [is_completed_week],
            [is_current_week],
            [is_completed_month],
            [is_completed_quarter],
            [is_completed_year],
            [current_week],
            [is_last_12_completed_months],
            [is_last_12_completed_months_30_day_delay],
            [is_current_year]
        )
        SELECT [date],
               [date_number],
               [year],
               [quarter_number],
               [quarter],
               [day_of_quarter_number],
               [year_quarter_number],
               [year_quarter],
               [week_number],
               [week],
               [year_week_number],
               [year_week],
               [month_number],
               [month],
               [day_of_month_number],
               [year_month_number],
               [year_month],
               [start_of_month],
               [end_of_month],
               [month_in_quarter_number],
               [day_of_week_number],
               [day_of_year_number],
               [day_of_week],
               [weekday_number],
               [is_working_day],
               [irish_seasons],
               [is_completed_day],
               [is_completed_week],
               [is_current_week],
               [is_completed_month],
               [is_completed_quarter],
               [is_completed_year],
               [current_week],
               [is_last_12_completed_months],
               [is_last_12_completed_months_30_day_delay],
               [is_current_year]
        FROM   [marts].[dim_date];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.dim_order_date';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
