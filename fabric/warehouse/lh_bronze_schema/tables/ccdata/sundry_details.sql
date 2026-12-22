-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[SundryDetails] (
    [TransType]             SMALLINT         NULL,
    [InvoiceNo]             VARCHAR (12)    NULL,
    [StockCode]             VARCHAR (50)    NULL,
    [Price]                 DECIMAL (19, 2) NULL,
    [Qty]                   INT             NULL,
    [VATValue]              DECIMAL (19, 2) NULL,
    [Cost]                  DECIMAL (19, 2) NULL,
    [Description]           VARCHAR (255)   NULL,
    [GroupSeqNo]            INT             NULL,
    [AnalysisDept]          VARCHAR (15)    NULL,
    [TaxCode]               SMALLINT         NULL,
    [StockPrice]            DECIMAL (19, 2) NULL,
    [SiteNo]                SMALLINT         NULL,
    [StockLocation]         VARCHAR (50)    NULL,
    [RefundItem]            BIT             NULL,
    [MultiBuyDiscount]      BIT             NULL,
    [Reason]                VARCHAR (255)   NULL,
    [row_modified_datetime] DATETIME2(6)        NULL -- ERP trigger-stamped; used for incremental ADF watermark loading
);
GO
