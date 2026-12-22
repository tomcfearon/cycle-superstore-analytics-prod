CREATE -- web categories
-- OR ALTER
VIEW [stg].[categories_products] AS
SELECT
    cast([idProduct] AS varchar(100)) AS item_group_id, -- Fix: was CAST AS int, causing INT/VARCHAR type mismatch in vw_int_web_product_integrated JOIN
    cast([idCategory] AS int) AS old_category_id
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [idProduct],
        [idCategory],
        [POrder]
        FROM [lh_bronze].[raw_css2].[categories_products]) AS [categories_products]
