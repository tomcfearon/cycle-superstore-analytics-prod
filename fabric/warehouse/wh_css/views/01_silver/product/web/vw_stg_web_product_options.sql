CREATE --web extra product details (color, size)
-- OR ALTER
VIEW [stg].[web_product_options] AS
SELECT
    CAST([idProduct] AS varchar(20)) AS web_product_id, -- Keep mixed-format web IDs such as v-gift-20 as text.
    [color] AS product_option_color,
    [size] AS product_option_size,
    [LastRefreshed] AS product_options_last_refreshed
FROM
( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT [idProduct],
    [color] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [color],
    [size] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [size],
    [LastRefreshed]
    FROM [lh_bronze].[raw_css2].[ProductOptions_T]) AS [ProductOptions_T];
