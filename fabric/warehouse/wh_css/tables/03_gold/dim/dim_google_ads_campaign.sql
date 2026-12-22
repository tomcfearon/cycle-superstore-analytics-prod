-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_google_ads_campaign] (
    [campaign_id]   BIGINT         NOT NULL,
    [campaign_name] VARCHAR (8000) NULL,
    [funnel_type]   VARCHAR (8000) NULL
);
GO
ALTER TABLE [marts].[dim_google_ads_campaign]
    ADD CONSTRAINT [PK_dim_google_ads_campaign] PRIMARY KEY NONCLUSTERED ([campaign_id]) NOT ENFORCED;
GO
