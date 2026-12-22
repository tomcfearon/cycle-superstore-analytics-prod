-- Source: BigQuery Data Transfer Service - Google Merchant Center (Price Competitiveness report).
-- Purpose: Daily per-product, per-country benchmark pricing versus market peers to assess pricing competitiveness.
-- Reference: https://docs.cloud.google.com/bigquery/docs/merchant-center-price-competitiveness-schema
CREATE
-- OR ALTER
VIEW [stg].[google_price_competitiveness] AS
SELECT
        t.[partition_date],
        t.[aggregator_id],
        t.[merchant_id],
        t.[id],
        t.[title],
        t.[brand],
        t.[offer_id] as product_key,
        t.[report_country_code],
        t.[product_type_l1],
        t.[product_type_l2],
        t.[product_type_l3],
        t.[product_type_l4],
        t.[product_type_l5],
        t.[category_l1],
        t.[category_l2],
        t.[category_l3],
        t.[category_l4],
        t.[category_l5],
        -- price fields: BigQuery view pre-converts from micro-units — values are already in EUR
        t.[price_value]           AS [price],
        t.[benchmark_price_value] AS [benchmark_price]
    FROM
        ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [partition_date],
            [aggregator_id],
            [merchant_id],
            [id] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [id],
            [title] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [title],
            [brand] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [brand],
            [offer_id] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [offer_id],
            [report_country_code] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [report_country_code],
            [product_type_l1] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type_l1],
            [product_type_l2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type_l2],
            [product_type_l3] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type_l3],
            [product_type_l4] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type_l4],
            [product_type_l5] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type_l5],
            [category_l1] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [category_l1],
            [category_l2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [category_l2],
            [category_l3] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [category_l3],
            [category_l4] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [category_l4],
            [category_l5] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [category_l5],
            [price_value],
            [price_currency] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [price_currency],
            [benchmark_price_value],
            [benchmark_price_currency] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [benchmark_price_currency]
            FROM [lh_bronze].[raw_google].[vw_PriceCompetitiveness]) AS t  -- ADF pipeline target; BigQuery view flattens price STRUCTs
