-- Source: BigQuery Data Transfer Service - Google Ads (AssetGroup, PMax).
-- Purpose: Performance Max asset-group metadata including campaign linkage, URLs, name, and status.
-- Reference: https://docs.cloud.google.com/bigquery/docs/google-ads-transformation
CREATE
-- OR ALTER
VIEW [stg].[google_ads_asset_group] AS
SELECT
        t.[asset_group_id],
        t.[asset_group_campaign],
        t.[asset_group_final_mobile_urls],
        t.[asset_group_final_urls],
        t.[asset_group_name],
        t.[asset_group_status],
        t.[_LATEST_DATE],
        t.[_DATA_DATE]
    FROM
        ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [asset_group_id] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_id],
            [asset_group_campaign] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_campaign],
            [asset_group_final_mobile_urls] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_final_mobile_urls],
            [asset_group_final_urls] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_final_urls],
            [asset_group_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_name],
            [asset_group_status] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [asset_group_status],
            [_LATEST_DATE],
            [_DATA_DATE]
            FROM [lh_bronze].[raw_google].[ads_AssetGroup_5605924582]) AS t
