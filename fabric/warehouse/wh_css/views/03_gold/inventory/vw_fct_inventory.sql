-- Daily stock-on-hand snapshots (one row per product per snapshot day); the semantic model reads it as 10 - Inventory.
CREATE VIEW [marts].[vw_fct_inventory]
AS
SELECT CAST ([product_key] AS VARCHAR (100)) AS [product_key],
       [quantity_on_hand_t1],
       [quantity_on_hand_cara],
       [query_date]
FROM   [stg].[inventory];
