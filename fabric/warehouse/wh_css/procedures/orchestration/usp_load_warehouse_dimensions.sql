CREATE PROCEDURE -- OR ALTER
-- Quick-run entry point for manual execution from this file:
-- EXEC [marts].[usp_load_warehouse_dimensions] @ForceFullLoad = 0, @ReprocessDays = 0;
[marts].[usp_load_warehouse_dimensions]
@ForceFullLoad BIT=0,
@ReprocessDays INT=0 -- > 0: incremental loaders only process the last N days (pl_load_marts reprocess_days); 0 = normal
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        EXECUTE [marts].[usp_load_dim_customer] @ForceFullLoad = @ForceFullLoad, @ReprocessDays = @ReprocessDays; --incremental 
        EXECUTE [marts].[usp_load_dim_employee] ;
        EXECUTE [marts].[usp_load_dim_engineer] ; -- role-playing copy of dim_employee (48 - Engineer); after dim_employee
        EXECUTE [marts].[usp_load_dim_product] @ForceFullLoad = @ForceFullLoad, @ReprocessDays = @ReprocessDays; --incremental 
        EXECUTE [marts].[usp_load_dim_transaction] @ForceFullLoad = @ForceFullLoad, @ReprocessDays = @ReprocessDays; --incremental 
        -- Small fixed or fully rebuilt dimensions the Direct Lake semantic model reads (formerly dbo semantic views)
        EXECUTE [marts].[usp_load_dim_order_channel] ;
        EXECUTE [marts].[usp_load_dim_order_time] ;
        EXECUTE [marts].[usp_load_dim_service_type] ;
        EXECUTE [marts].[usp_load_dim_google_ads_campaign] ;
    END TRY
    BEGIN CATCH
        DECLARE @error_message AS NVARCHAR (4000) = CONCAT('marts.usp_load_warehouse_dimensions failed: ', ERROR_MESSAGE());
        THROW 51000, @error_message, 1;
    END CATCH
END