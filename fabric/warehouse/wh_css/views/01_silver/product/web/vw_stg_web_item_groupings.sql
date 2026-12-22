CREATE --web product groupings table parent level
-- OR ALTER
VIEW [stg].[web_item_groupings] AS
SELECT
    CAST([item_group_id] AS VARCHAR(100))  AS [item_group_id],
    [link] AS item_grouping_link,
    [image_link] AS item_grouping_image_link,
    [image_links] AS item_grouping_image_links,
    [BrandName] AS item_grouping_brand_name,
    [idCategory] AS item_grouping_category_id,
    [product_type] AS item_grouping_product_type,
    [gpc_path] AS item_grouping_gpc_path,
    [details] AS item_grouping_details,
    [gender_name] AS item_grouping_gender_name,
    [material_name] AS item_grouping_material_name,
    [LastRefreshed] AS item_groupings_last_refreshed
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [item_group_id],
        [link] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [link],
        [image_link] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [image_link],
        [image_links] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [image_links],
        [BrandName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [BrandName],
        [idCategory],
        [product_type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [product_type],
        [gpc_path] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [gpc_path],
        [details] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [details],
        [gender_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [gender_name],
        [material_name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [material_name],
        [LastRefreshed]
        FROM [lh_bronze].[raw_css2].[ItemGroupings_T]) AS [ItemGroupings_T]
