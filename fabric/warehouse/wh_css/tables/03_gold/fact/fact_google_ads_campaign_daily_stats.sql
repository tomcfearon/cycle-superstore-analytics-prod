-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
-- Purpose: Persist additive Google Ads campaign-day performance for semantic reporting.
CREATE TABLE [marts].[fct_google_ads_campaign_daily_stats] (
    [campaign_name]      varchar(max)  NULL,
    [campaign_id]        BIGINT          NULL,
    [stats_date]         DATE            NULL,
    [total_clicks]       BIGINT          NULL,
    [total_impressions]  BIGINT          NULL,
    [total_cost]         DECIMAL (19, 6) NULL,
    [total_interactions] BIGINT          NULL,
    [funnel_type]        varchar(max)  NULL
)
GO
