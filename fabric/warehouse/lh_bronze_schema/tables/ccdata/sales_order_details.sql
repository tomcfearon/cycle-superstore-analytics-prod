-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[SaleOrderDetails] (
    [TransType]          SMALLINT         NULL,
    [InvoiceNo]          VARCHAR (12)    NULL,
    [StockCode]          VARCHAR (50)    NULL,
    [Price]              DECIMAL (19, 2) NULL,
    [Qty]                INT             NULL,
    [VATValue]           DECIMAL (19, 2) NULL,
    [Cost]               DECIMAL (19, 2) NULL,
    [Description]        VARCHAR (255)   NULL,
    [Reason]             VARCHAR (255)   NULL,
    [GroupSeqNo]         INT             NULL,
    [QtyTaken]           INT             NULL,
    [AnalysisDept]       VARCHAR (15)    NULL,
    [OrigPrice]          DECIMAL (19, 2) NULL,
    [OrigVATValue]       DECIMAL (19, 2) NULL,
    [TaxCode]            SMALLINT         NULL,
    [ModelNo]            VARCHAR (50)    NULL,
    [StatusItemType]     SMALLINT         NULL,
    [StockPrice]         DECIMAL (19, 2) NULL,
    [SiteNo]             SMALLINT         NULL,
    [StockLocation]      VARCHAR (50)    NULL,
    [RequestID]          INT             NULL,
    [BikePulled]         SMALLINT         NULL,
    [DiscountApprovedBy] INT             NULL,
    [MultiBuyDiscount]   BIT             NULL,
    [BrakeSetup]         INT             NULL
);
GO
