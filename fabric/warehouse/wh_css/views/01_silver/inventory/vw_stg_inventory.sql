CREATE
-- OR ALTER
VIEW [stg].[inventory] AS
SELECT
    inv.[stock_key]     AS [product_key], -- source column aliased to domain name at stg boundary
    inv.[quantity_on_hand_t1],
    inv.[quantity_on_hand_t2],
    inv.[quantity_on_hand_cara],
    CAST(inv.[query_datetime] AS DATE) AS query_date
-- Read the inventory snapshot from its dedicated raw schema
FROM ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT CAST(REPLACE([stock_key], NCHAR(173), '') AS VARCHAR (MAX)) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [stock_key], -- soft hyphens (pasted from Giant's catalogue) stripped: the warehouse collation ignores them, so codes would collide
    [quantity_on_hand_t1],
    [quantity_on_hand_t2],
    [quantity_on_hand_cara],
    [query_datetime],
    [query_date]
    FROM [lh_bronze].[raw_ccdata].[Inventory]) AS inv;
