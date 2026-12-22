-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_google].[ads_AccountConversionStats_5605924582] (
    [customer_id]                         BIGINT         NULL,
    [metrics_conversions]                 FLOAT          NULL,
    [metrics_conversions_value]           FLOAT          NULL,
    [metrics_value_per_conversion]        FLOAT          NULL,
    [segments_ad_network_type]            varchar(max) NULL,
    [segments_click_type]                 varchar(max) NULL,
    [segments_conversion_action]          varchar(max) NULL,
    [segments_conversion_action_category] varchar(max) NULL,
    [segments_conversion_action_name]     varchar(max) NULL,
    [segments_date]                       DATETIME2 (7)  NULL,
    [segments_day_of_week]                varchar(max) NULL,
    [segments_device]                     varchar(max) NULL,
    [segments_month]                      DATETIME2 (7)  NULL,
    [segments_quarter]                    DATETIME2 (7)  NULL,
    [segments_slot]                       varchar(max) NULL,
    [segments_week]                       DATETIME2 (7)  NULL,
    [segments_year]                       BIGINT         NULL,
    [_LATEST_DATE]                        DATETIME2 (7)  NULL,
    [_DATA_DATE]                          DATETIME2 (7)  NULL
);
GO
