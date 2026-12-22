CREATE
-- OR ALTER
VIEW [int].[product_counts] AS
SELECT   m.product_key,
         s.date_counted,
         MAX(s.location_name) AS location_name,
         SUM(s.quantity_on_hand) AS quantity_on_hand,
         SUM(s.quantity_on_order) AS quantity_on_order,
         SUM(s.quantity_reserved) AS quantity_reserved
FROM     [stg].[product_counts] AS s
         INNER JOIN
         [int].[product_code_to_product_key_mapping] AS m
         ON m.product_id = s.product_id
WHERE    s.date_counted IS NOT NULL
         AND s.date_counted >= '20210101' -- Keep count snapshots from 2021 onward.
GROUP BY m.product_key, s.date_counted;


-- SELECT * FROM [int].[product_counts]