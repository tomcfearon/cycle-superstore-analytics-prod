-- Product-count snapshots are aggregated and filtered in the intermediate layer.
CREATE VIEW [marts].[vw_fct_product_counts]
AS
SELECT product_key,
       date_counted,
       location_name,
       quantity_on_hand,
       quantity_on_order
FROM   [int].[product_counts];