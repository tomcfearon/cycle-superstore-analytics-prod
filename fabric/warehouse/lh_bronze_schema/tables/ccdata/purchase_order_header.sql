-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[PurchaseOrderHeader] (
    [OrderNo]             VARCHAR (12)    NULL,
    [Salesperson]         VARCHAR (50)    NULL,
    [SupplierCode]        VARCHAR (50)    NULL,
    [OrderDate]           DATETIME2(6)        NULL,
    [DueIn]               DATETIME2(6)        NULL,
    [OrderRef]            VARCHAR (255)   NULL,
    [Notes]               VARCHAR (4000)  NULL,
    [SiteNo]              SMALLINT         NULL,
    [AdditionalCost]      DECIMAL (19, 2) NULL,
    [OrderRefTotal]       DECIMAL (19, 2) NULL,
    [ConversionRateGBP]   DECIMAL (4, 2)  NULL,
    [DeliveryNoteNo]      VARCHAR (50)    NULL,
    [TransType]           SMALLINT         NULL,
    [GoodsInDate]         DATETIME2(6)        NULL,
    [GoodsInSalesPerson]  VARCHAR (50)    NULL,
    [SettlementDiscount]  DECIMAL (19, 2) NULL,
    -- Preserve live raw landing fields surfaced by the source purchase-order feed.
    [BulkOrder]           INT             NULL,
    [DiscountReceived]    DECIMAL (19, 2) NULL,
    [ShippingCostPerBike] DECIMAL (19, 2) NULL
);
GO
