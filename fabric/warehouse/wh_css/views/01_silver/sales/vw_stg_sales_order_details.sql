CREATE
-- OR ALTER
VIEW [stg].[sales_order_details] AS
SELECT
    sod.TransType AS trans_type,
    sod.InvoiceNo AS order_number,
    ISNULL(sod.StockCode, 'MISC') AS product_id,
    sod.StockCode AS stock_code,
    sod.Price AS price,
    sod.Qty AS quantity,
    sod.VATValue AS vat_amount,
    sod.Cost AS unit_cost,
    (sod.Cost * sod.Qty) AS cost,
    sod.[Description] AS [description],
    sod.Reason AS reason,
    sod.GroupSeqNo AS line_sequence_number,
    sod.QtyTaken AS quantity_taken,
    sod.AnalysisDept AS analysis_dept,
    sod.OrigPrice AS orig_price,
    sod.OrigVATValue AS orig_vat_value,
    sod.TaxCode AS tax_code,
    sod.ModelNo AS model_no,
    sod.StatusItemType AS status_item_type,
    sod.StockPrice AS unit_price_before_discount,
    sod.SiteNo AS site_no,
    sod.StockLocation AS stock_location,
    NULLIF(sod.RequestID, 0) AS request_id,
    sod.RequestID AS request_id_raw,
    CASE
        WHEN sod.BikePulled IS NULL THEN 0
        WHEN sod.BikePulled = 2 THEN 1
        ELSE sod.BikePulled
    END AS is_pulled,
    sod.BikePulled AS bike_pulled,
    sod.DiscountApprovedBy AS discount_approver_id,
    sod.MultiBuyDiscount AS multi_buy_discount,
    sod.BrakeSetup AS brake_setup
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [TransType],
        [InvoiceNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [InvoiceNo],
        CAST(REPLACE([StockCode], NCHAR(173), '') AS VARCHAR (50)) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockCode], -- soft hyphens (pasted from Giant's catalogue) stripped: the warehouse collation ignores them, so codes would collide
        [Price],
        [Qty],
        [VATValue],
        [Cost],
        [Description] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Description],
        [Reason] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Reason],
        [GroupSeqNo],
        [QtyTaken],
        [AnalysisDept] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [AnalysisDept],
        [OrigPrice],
        [OrigVATValue],
        [TaxCode],
        CAST(REPLACE([ModelNo], NCHAR(173), '') AS VARCHAR (50)) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ModelNo], -- soft hyphens (pasted from Giant's catalogue) stripped: the warehouse collation ignores them, so codes would collide
        [StatusItemType],
        [StockPrice],
        [SiteNo],
        [StockLocation] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockLocation],
        [RequestID],
        [BikePulled],
        [DiscountApprovedBy],
        [MultiBuyDiscount],
        [BrakeSetup]
        FROM [lh_bronze].[raw_ccdata].[SaleOrderDetails]) AS sod
WHERE
    sod.InvoiceNo IS NOT NULL;
