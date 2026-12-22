CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_fct_xero_bank_transaction_credits];
[marts].[usp_load_fct_xero_bank_transaction_credits]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_fct_xero_bank_transaction_credits';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE [marts].[fct_xero_bank_transaction_credits];
        INSERT INTO [marts].[fct_xero_bank_transaction_credits] (
            bank_transaction_id,
            transaction_date,
            contact_name,
            contact_type,
            account_code,
            amount,
            tax_amount,
            [description],
            currency_code,
            updated_date_utc
        )
        SELECT bank_transaction_id,
               transaction_date,
               contact_name,
               contact_type,
               account_code,
               amount,
               tax_amount,
               [description],
               currency_code,
               updated_date_utc
        FROM   [marts].[vw_fct_xero_bank_transaction_credits];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.fct_xero_bank_transaction_credits';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
