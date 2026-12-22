-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[RepairsDetails] (
    [FaultNo]               VARCHAR (12)    NULL,
    [StockCode]             VARCHAR (50)    NULL,
    [Description]           VARCHAR (255)   NULL,
    [Qty]                   INT             NULL,
    [CostPrice]             DECIMAL (19, 2) NULL,
    [SellPrice]             DECIMAL (19, 4) NULL,
    [GroupSeqNo]            INT             NULL,
    [SiteNo]                SMALLINT         NULL,
    [StockLocation]         VARCHAR (50)    NULL,
    [Credited]              BIT             NULL,
    [CreditNo]              VARCHAR (12)    NULL,
    [Broken]                BIT             NULL,
    [Reason]                VARCHAR (255)   NULL,
    [ItemType]              SMALLINT         NULL,
    [RequestID]             INT             NULL,
    [DiscountApprovedBy]    INT             NULL,
    [MultiBuyDiscount]      BIT             NULL,
    [StockPrice]            DECIMAL (19, 2) NULL,
    [TaxCode]               SMALLINT         NULL,
    [QtyTaken]              INT             NULL,
    [row_modified_datetime] DATETIME2(6)        NULL -- ERP trigger-stamped; used for incremental ADF watermark loading
);
GO
