-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_google_daily_product_performance] (
    [performance_date]  DATE           NOT NULL,
    [product_id]        varchar(510) NOT NULL,
    [destination]       varchar(40)  NULL,
    [product_key]         VARCHAR (52)   NULL,
    [total_impressions] BIGINT         NULL,
    [total_clicks]      BIGINT         NULL
)
GO
