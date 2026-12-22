GO
CREATE
-- OR ALTER
VIEW [stg].[purchase_order_details] AS
SELECT p.OrderNo AS order_no,
    p.SeqNo AS line_no,
    p.ItemType AS item_type,
    --main is 0,4,6,8,9,12,15
    p.ModelNo AS stock_code,
    --- not sku
    p.Make AS brand,
    p.Description AS description,
    NULLIF(p.Colour, '') AS colour,
    p.PartNo AS part_no,
    --relevance?
    p.StockLocation AS stock_location,
    p.Qty AS qty,
    p.QtyReceived AS qty_received,
    p.Cost AS cost,
    p.RetailPrice AS retail_price,
    p.TradePrice AS trade_price,
    NULLIF(p.SpecialPrice, 0) AS special_price,
    p.BookedDate AS booked_date,
    p.SiteNo AS site_no,
    --useless
    CASE
        WHEN p.ItemType IN (0, 4, 6, 8, 9, 12, 15) THEN 'main'
        ELSE 'sundry'
    END AS item_category
FROM ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT [OrderNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [OrderNo],
    [SeqNo],
    [ItemType],
    CAST(REPLACE([ModelNo], NCHAR(173), '') AS VARCHAR (50)) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ModelNo], -- soft hyphens (pasted from Giant's catalogue) stripped: the warehouse collation ignores them, so codes would collide
    [Make] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Make],
    [Description] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Description],
    [Colour] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Colour],
    [PartNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [PartNo],
    [StockLocation] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockLocation],
    [Qty],
    [QtyReceived],
    [Cost],
    [RetailPrice],
    [TradePrice],
    [SpecialPrice],
    [BookedDate],
    [SiteNo]
    FROM [lh_bronze].[raw_ccdata].[PurchaseOrderDetails]) AS p;


-- SELECT TOP 100 * FROM [stg].[purchase_order_details]
-- WHERE order_no = '1/15411'
