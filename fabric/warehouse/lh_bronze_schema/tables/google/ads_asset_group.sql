-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_google].[ads_AssetGroup_5605924582] (
    [asset_group_id]                varchar(max) NULL,
    [asset_group_campaign]          varchar(max) NULL,
    [asset_group_final_mobile_urls] varchar(max) NULL,
    [asset_group_final_urls]        varchar(max) NULL,
    [asset_group_name]              varchar(max) NULL,
    [asset_group_status]            varchar(max) NULL,
    [_LATEST_DATE]                  DATETIME2 (7)  NULL,
    [_DATA_DATE]                    DATETIME2 (7)  NULL
);
GO
