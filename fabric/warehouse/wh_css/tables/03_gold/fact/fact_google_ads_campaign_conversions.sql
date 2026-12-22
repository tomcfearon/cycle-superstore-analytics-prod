-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_google_ads_campaign_conversions] (
    [campaign_name]              varchar(max) NULL,
    [campaign_id]                BIGINT         NULL,
    [conversion_action_category] varchar(max) NULL,
    [conversion_date]            DATE           NULL,
    [total_conversions]          FLOAT (53)     NULL,
    [total_conversions_value]    FLOAT (53)     NULL,
    [funnel_type]                varchar(max) NULL
)
GO
-- SELECT TOP (1000)
--     campaign_name,
--     campaign_id,
--     conversion_action_category,
--     conversion_date,
--     total_conversions,
--     total_conversions_value,
--     funnel_type
-- FROM
--     [marts].[fct_google_ads_campaign_conversions]
-- ORDER BY conversion_date DESC;
-- GO
GO
