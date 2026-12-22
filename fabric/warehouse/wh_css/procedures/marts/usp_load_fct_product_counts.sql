CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_fct_product_counts];
[marts].[usp_load_fct_product_counts]
@ForceFullLoad BIT=0 -- accepted for a uniform orchestrator call; this table is always fully rebuilt
AS
BEGIN
    -- Stock-count snapshots, read by the semantic model as 20 - Product Counts.
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_fct_product_counts';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Small table: rebuild it completely on every load
        TRUNCATE TABLE [marts].[fct_product_counts];
        INSERT INTO [marts].[fct_product_counts] (
            [product_key],
            [date_counted],
            [location_name],
            [quantity_on_hand],
            [quantity_on_order]
        )
        SELECT [product_key],
               [date_counted],
               [location_name],
               [quantity_on_hand],
               [quantity_on_order]
        FROM   [marts].[vw_fct_product_counts];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.fct_product_counts';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END
