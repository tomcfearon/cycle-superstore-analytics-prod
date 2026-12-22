-- Source: BigQuery Data Transfer Service - Google Ads (CampaignLabel).
-- Purpose: Campaign-to-label mapping snapshot used for campaign classification and grouping.
-- Reference: https://docs.cloud.google.com/bigquery/docs/google-ads-transformation
CREATE
-- OR ALTER
VIEW [stg].[google_ads_campaign_label] AS
SELECT
        t.[campaign_id],
        t.[label_id],
        t.[campaign_label_campaign],
        t.[campaign_label_label],
        t.[campaign_label_resource_name],
        t.[campaign_name],
        t.[label_name],
        t.[label_resource_name],
        t.[_LATEST_DATE],
        t.[_DATA_DATE]
    FROM
        ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [campaign_id],
            [label_id],
            [campaign_label_campaign] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [campaign_label_campaign],
            [campaign_label_label] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [campaign_label_label],
            [campaign_label_resource_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [campaign_label_resource_name],
            [campaign_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [campaign_name],
            [label_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [label_name],
            [label_resource_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [label_resource_name],
            [_LATEST_DATE],
            [_DATA_DATE]
            FROM [lh_bronze].[raw_google].[ads_CampaignLabel_5605924582]) AS t



