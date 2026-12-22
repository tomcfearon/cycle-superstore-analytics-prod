-- ERP counted quantities by product and location; box SKUs are excluded.
CREATE
--OR ALTER
VIEW [stg].[product_counts] AS
SELECT
    sc.StockCode AS product_id,
    sc.StockLocation AS location_name,
    sc.QtyOnHand AS quantity_on_hand,
    sc.QtyOnOrder AS quantity_on_order,
    sc.QtyReserved AS quantity_reserved,
    sc.MinStockLevel AS min_stock_level,
    sc.DateSold AS date_sold,
    sc.MaxStockLevel AS max_stock_level,
    sc.QtyFaulty AS quantity_faulty,
    CAST(sc.DateCounted AS DATE) AS date_counted,
    CAST(sc.DateCounted AS TIME) AS counted_time,
    sc.BinNo AS bin_no
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT CAST(REPLACE([StockCode], NCHAR(173), '') AS VARCHAR (50)) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockCode], -- soft hyphens (pasted from Giant's catalogue) stripped: the warehouse collation ignores them, so codes would collide
        [StockLocation] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockLocation],
        [QtyOnHand],
        [QtyOnOrder],
        [QtyReserved],
        [MinStockLevel],
        [DateSold],
        [MaxStockLevel],
        [QtyFaulty],
        [DateCounted],
        [BinNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [BinNo]
        FROM [lh_bronze].[raw_ccdata].[StockCountedLocations]) AS sc
WHERE
    sc.StockCode NOT LIKE '%-BOX'