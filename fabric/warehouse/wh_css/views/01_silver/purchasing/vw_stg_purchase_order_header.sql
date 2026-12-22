GO
CREATE
-- OR ALTER
VIEW [stg].[purchase_order_header] AS
SELECT p.OrderNo AS order_no,
    p.Salesperson AS salesperson,
    p.SupplierCode AS supplier_code,
    p.OrderDate AS order_date,
    p.DueIn AS due_in_date,
    p.OrderRef AS order_ref,
    NULLIF(p.Notes, '') AS notes,
    p.SiteNo AS site_no,
    --useless
    p.AdditionalCost AS additional_cost,
    p.OrderRefTotal AS order_ref_total,
    p.ConversionRateGBP AS conversion_rate_gbp,
    p.DeliveryNoteNo AS delivery_note_no,
    p.TransType AS trans_type,
    -- 1 input 2 transfer
    p.GoodsInDate AS goods_in_date,
    p.GoodsInSalesPerson AS goods_in_salesperson,
    p.SettlementDiscount AS settlement_discount
FROM ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT [OrderNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [OrderNo],
    [Salesperson] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Salesperson],
    [SupplierCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [SupplierCode],
    [OrderDate],
    [DueIn],
    [OrderRef] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [OrderRef],
    [Notes] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Notes],
    [SiteNo],
    [AdditionalCost],
    [OrderRefTotal],
    [ConversionRateGBP],
    [DeliveryNoteNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [DeliveryNoteNo],
    [TransType],
    [GoodsInDate],
    [GoodsInSalesPerson] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [GoodsInSalesPerson],
    [SettlementDiscount],
    [BulkOrder],
    [DiscountReceived],
    [ShippingCostPerBike]
    FROM [lh_bronze].[raw_ccdata].[PurchaseOrderHeader]) AS p;
