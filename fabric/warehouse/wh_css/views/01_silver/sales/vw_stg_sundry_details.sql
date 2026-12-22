CREATE
-- OR ALTER
VIEW [stg].[sundry_details] AS
SELECT
    sd.TransType AS trans_type,
    sd.InvoiceNo AS invoice_no,
    sd.StockCode AS stock_code,
    sd.Price AS price,
    sd.Qty AS qty,
    sd.VATValue AS vat_value,
    sd.Cost AS cost,
    sd.[Description] AS [description],
    sd.GroupSeqNo AS group_seq_no,
    sd.AnalysisDept AS analysis_dept,
    sd.TaxCode AS tax_code,
    sd.StockPrice AS stock_price,
    sd.SiteNo AS site_no,
    sd.StockLocation AS stock_location,
    sd.RefundItem AS refund_item,
    sd.MultiBuyDiscount AS multi_buy_discount,
    sd.Reason AS reason
    -- row_modified_datetime removed: SundryDetails is full-reload (DROP + autoCreate each ADF run)
    -- so the column never survives the pipeline. Not consumed by any downstream view.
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
        [GroupSeqNo],
        [AnalysisDept] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [AnalysisDept],
        [TaxCode],
        [StockPrice],
        [SiteNo],
        [StockLocation] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [StockLocation],
        [RefundItem],
        [MultiBuyDiscount],
        [Reason] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Reason],
        [row_modified_datetime]
        FROM [lh_bronze].[raw_ccdata].[SundryDetails]) AS sd;
