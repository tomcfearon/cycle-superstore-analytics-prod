CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file:
-- EXEC [marts].[usp_load_warehouse_freshness];
[marts].[usp_load_warehouse_freshness]
@ForceFullLoad BIT=0 -- accepted for a uniform pipeline call; both tables are always fully rebuilt
AS
BEGIN
    -- Last step of pl_load_marts, after the dimension and fact loads: the date dimension's completion flags and the
    -- report "Last Refreshed" cards both read meta.refresh_log, so they must see this run's fact loads.
    SET NOCOUNT ON;
    BEGIN TRY
        EXECUTE [marts].[usp_load_dim_date] ;
        EXECUTE [marts].[usp_load_dim_order_date] ; -- role-playing copy of dim_date (49 - Order Date); after dim_date
        EXECUTE [marts].[usp_load_refresh_status] ; -- last, so it also lists dim_date's load
    END TRY
    BEGIN CATCH
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT('marts.usp_load_warehouse_freshness failed: ', ERROR_MESSAGE());
        THROW 51000, @error_message, 1;
    END CATCH
END
