-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[QuotationDetails] (
    [QuoteNo]            VARCHAR (12)    NULL,
    [ModelNo]            VARCHAR (50)    NULL,
    [Make]               VARCHAR (50)    NULL,
    [Price]              DECIMAL (19, 2) NULL,
    [Qty]                INT             NULL,
    [ItemType]           SMALLINT         NULL,
    [ItemPrice]          DECIMAL (19, 2) NULL,
    [GroupSeqNo]         INT             NULL,
    [Description]        VARCHAR (255)   NULL,
    [AnalysisDept]       VARCHAR (15)    NULL,
    [TaxCode]            SMALLINT         NULL,
    [StockPrice]         DECIMAL (19, 2) NULL,
    [SiteNo]             SMALLINT         NULL,
    [Reason]             VARCHAR (255)   NULL,
    [DiscountApprovedBy] INT             NULL,
    [MultiBuyDiscount]   BIT             NULL
);
GO
