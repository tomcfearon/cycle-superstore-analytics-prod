-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[Quotations] (
    [QuoteNo]      VARCHAR (12)    NULL,
    [QuoteDate]    DATETIME2(6)        NULL,
    [Salesperson]  VARCHAR (50)    NULL,
    [CustomerCode] VARCHAR (12)    NULL,
    [Source]       VARCHAR (20)    NULL,
    [TotalValue]   DECIMAL (19, 2) NULL,
    [InvoiceNo]    VARCHAR (12)    NULL,
    [ConvertType]  VARCHAR (2)     NULL,
    [TaxCode]      SMALLINT         NULL,
    [SiteNo]       SMALLINT         NULL,
    [QuoteRef]     VARCHAR (255)   NULL,
    [InvCustCode]  VARCHAR (12)    NULL,
    [InStoreMemo]  VARCHAR (8000)  NULL,
    [OrderStatus]  VARCHAR (50)    NULL,
    [PoNo]         VARCHAR (255)   NULL,
    [PoValue]      DECIMAL (19, 2) NULL
);
GO
