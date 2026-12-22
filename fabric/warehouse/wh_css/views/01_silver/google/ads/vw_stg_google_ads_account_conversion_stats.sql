-- Source: BigQuery Data Transfer Service - Google Ads (AccountConversionStats).
-- Purpose: Account-level conversion metrics with conversion-action, time, and device segmentation.
-- Reference: https://docs.cloud.google.com/bigquery/docs/google-ads-transformation
CREATE
-- OR ALTER
VIEW [stg].[google_ads_account_conversion_stats] AS
SELECT
        t.[customer_id],
        t.[metrics_conversions],
        t.[metrics_conversions_value],
        t.[metrics_value_per_conversion],
        t.[segments_ad_network_type],
        t.[segments_click_type],
        t.[segments_conversion_action],
        t.[segments_conversion_action_category],
        t.[segments_conversion_action_name],
        t.[segments_date],
        t.[segments_day_of_week],
        t.[segments_device],
        t.[segments_month],
        t.[segments_quarter],
        t.[segments_slot],
        t.[segments_week],
        t.[segments_year],
        t.[_LATEST_DATE],
        t.[_DATA_DATE]
    FROM
        ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [customer_id],
            [metrics_conversions],
            [metrics_conversions_value],
            [metrics_value_per_conversion],
            [segments_ad_network_type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_ad_network_type],
            [segments_click_type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_click_type],
            [segments_conversion_action] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_conversion_action],
            [segments_conversion_action_category] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_conversion_action_category],
            [segments_conversion_action_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_conversion_action_name],
            [segments_date],
            [segments_day_of_week] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_day_of_week],
            [segments_device] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_device],
            [segments_month],
            [segments_quarter],
            [segments_slot] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_slot],
            [segments_week],
            [segments_year],
            [_LATEST_DATE],
            [_DATA_DATE]
            FROM [lh_bronze].[raw_google].[ads_AccountConversionStats_5605924582]) AS t
