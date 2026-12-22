-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_google].[vw_PriceInsights] (
    -- BigQuery view flattens the price STRUCT into separate value/currency columns (already in EUR, not micro-units)
    [partition_date]                        DATE            NULL,
    [aggregator_id]                         BIGINT          NULL,
    [merchant_id]                           BIGINT          NULL,
    [id]                                    varchar(max)  NULL,
    [title]                                 varchar(max)  NULL,
    [brand]                                 varchar(max)  NULL,
    [predicted_impressions_change_fraction] FLOAT (53)      NULL,
    [predicted_clicks_change_fraction]      FLOAT (53)      NULL,
    [predicted_conversions_change_fraction] FLOAT (53)      NULL,
    [offer_id]                              varchar(max)  NULL,
    [product_type_l1]                       varchar(max)  NULL,
    [product_type_l2]                       varchar(max)  NULL,
    [product_type_l3]                       varchar(max)  NULL,
    [product_type_l4]                       varchar(max)  NULL,
    [product_type_l5]                       varchar(max)  NULL,
    [category_l1]                           varchar(max)  NULL,
    [category_l2]                           varchar(max)  NULL,
    [category_l3]                           varchar(max)  NULL,
    [category_l4]                           varchar(max)  NULL,
    [category_l5]                           varchar(max)  NULL,
    [price_value]                           DECIMAL (18, 4) NULL,
    [price_currency]                        varchar(20)   NULL,
    [suggested_price_value]                 DECIMAL (18, 4) NULL,
    [suggested_price_currency]              varchar(20)   NULL
);
GO
