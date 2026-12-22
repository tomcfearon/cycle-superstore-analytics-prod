-- Source: BigQuery Data Transfer Service - Google Ads (AccountBasicStats).
-- Purpose: Account-level daily basic performance metrics (clicks, conversions, cost, impressions, interactions) segmented by date/network/device/slot.
-- Reference: https://docs.cloud.google.com/bigquery/docs/google-ads-transformation
CREATE
-- OR ALTER
VIEW [stg].[google_ads_account_basic] AS
SELECT
        t.[customer_id],
        t.[metrics_clicks],
        t.[metrics_conversions],
        t.[metrics_conversions_value],
        t.[metrics_cost_micros],
        t.[metrics_impressions],
        t.[metrics_interaction_event_types],
        t.[metrics_interactions],
        t.[metrics_view_through_conversions],
        t.[segments_ad_network_type],
        t.[segments_date],
        t.[segments_device],
        t.[segments_slot],
        t.[_LATEST_DATE],
        t.[_DATA_DATE]
    FROM
        ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [customer_id],
            [metrics_clicks],
            [metrics_conversions],
            [metrics_conversions_value],
            [metrics_cost_micros],
            [metrics_impressions],
            [metrics_interaction_event_types] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [metrics_interaction_event_types],
            [metrics_interactions],
            [metrics_view_through_conversions],
            [segments_ad_network_type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_ad_network_type],
            [segments_date],
            [segments_device] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_device],
            [segments_slot] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [segments_slot],
            [_LATEST_DATE],
            [_DATA_DATE]
            FROM [lh_bronze].[raw_google].[ads_AccountBasicStats_5605924582]) AS t
