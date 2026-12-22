-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_google].[vw_daily_product_performance]
(

    [partition_date]    DATE           NOT NULL,
    [offer_id]          varchar(510) NOT NULL,
    [destination]       varchar(40)  NULL,
    [total_impressions] BIGINT         NULL,
    [total_clicks]      BIGINT         NULL
);
GO
