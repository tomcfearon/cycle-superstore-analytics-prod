CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file.
-- EXEC [marts].[usp_load_fct_google_ads_campaign_conversions];
[marts].[usp_load_fct_google_ads_campaign_conversions]
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @proc_name AS sysname = 'marts.usp_load_fct_google_ads_campaign_conversions';
    DECLARE @started_at AS DATETIME2 (3) = SYSDATETIME();
    DECLARE @rows_inserted AS INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE [marts].[fct_google_ads_campaign_conversions];
        INSERT INTO [marts].[fct_google_ads_campaign_conversions] (
            campaign_id,
            conversion_action_category,
            conversion_date,
            total_conversions,
            total_conversions_value
        )
        SELECT campaign_id,
               conversion_action_category,
               conversion_date,
               total_conversions,
               total_conversions_value
        FROM   [marts].[vw_fct_google_ads_campaign_conversions];
        SET @rows_inserted = @@ROWCOUNT;
        COMMIT TRANSACTION;
        -- Log the load (append-only; see meta.usp_log_refresh)
        EXECUTE [meta].[usp_log_refresh] @table_name = 'marts.fct_google_ads_campaign_conversions';
        PRINT CONCAT(@proc_name, ' succeeded. Rows inserted: ', @rows_inserted, '. Duration (ms): ', DATEDIFF(ms, @started_at, SYSDATETIME()));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT(@proc_name, ' failed: ', ERROR_MESSAGE());
        THROW 50000, @error_message, 1;
    END CATCH
END