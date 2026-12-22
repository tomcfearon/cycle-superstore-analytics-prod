-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[PurchaseOrderDetails] (
    [OrderNo]       VARCHAR (12)    NULL,
    [Qty]           INT             NULL,
    [Cost]          DECIMAL (19, 3) NULL,
    [QtyReceived]   INT             NULL,
    [SeqNo]         INT             NULL,
    [ItemType]      SMALLINT         NULL,
    [ModelNo]       VARCHAR (50)    NULL,
    [StockLocation] VARCHAR (50)    NULL,
    [Make]          VARCHAR (50)    NULL,
    [Description]   VARCHAR (255)   NULL,
    [Colour]        VARCHAR (50)    NULL,
    [PartNo]        VARCHAR (50)    NULL,
    [SiteNo]        SMALLINT         NULL,
    [BookedDate]    DATETIME2(6)        NULL,
    [RetailPrice]   DECIMAL (19, 3) NULL,
    [TradePrice]    DECIMAL (19, 3) NULL,
    [SpecialPrice]  BIT             NULL
);
GO
