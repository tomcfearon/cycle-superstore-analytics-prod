-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_google].[ads_CampaignLabel_5605924582] (
    [campaign_id]                  BIGINT         NULL,
    [label_id]                     BIGINT         NULL,
    [campaign_label_campaign]      varchar(max) NULL,
    [campaign_label_label]         varchar(max) NULL,
    [campaign_label_resource_name] varchar(max) NULL,
    [campaign_name]                varchar(max) NULL,
    [label_name]                   varchar(max) NULL,
    [label_resource_name]          varchar(max) NULL,
    [_LATEST_DATE]                 DATETIME2 (7)  NULL,
    [_DATA_DATE]                   DATETIME2 (7)  NULL
);
GO
