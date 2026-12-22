CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_fct_employee_payroll_hours];
[marts].[usp_load_fct_employee_payroll_hours]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Hourly staff timecard hours (Bizimply), read by the semantic model as 19 - Employee Payroll Hours.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_fct_employee_payroll_hours';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[fct_employee_payroll_hours];
        INSERT INTO [marts].[fct_employee_payroll_hours] (
            [bizimply_ref_numb],
            [bizimply_unique_id],
            [employee_key],
            [week_start_date],
            [shift_date],
            [hours],
            [base_pay_rate],
            [paid_amount_per_week],
            [is_employee_unmatched]
        )
        SELECT [bizimply_ref_numb],
               [bizimply_unique_id],
               [employee_key],
               [week_start_date],
               [shift_date],
               [hours],
               [base_pay_rate],
               [paid_amount_per_week],
               [is_employee_unmatched]
        FROM   [marts].[vw_employee_timecards_hours];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.fct_employee_payroll_hours';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
