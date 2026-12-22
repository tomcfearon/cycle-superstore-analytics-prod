-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_xero].[Invoices] (
    [InvoiceID]      varchar(max) NULL,
    [InvoiceNumber]  varchar(max) NULL,
    [Reference]      varchar(max) NULL,
    [Type]           varchar(max) NULL,
    [Status]         varchar(max) NULL,
    [InvoiceDate]    varchar(max) NULL, -- Xero epoch string, e.g. /Date(1518685950940+0000)/
    [DueDate]        varchar(max) NULL, -- Xero epoch string
    [SubTotal]       FLOAT          NULL,
    [TotalTax]       FLOAT          NULL,
    [Total]          FLOAT          NULL,
    [AmountDue]      FLOAT          NULL,
    [AmountPaid]     FLOAT          NULL,
    [AmountCredited] FLOAT          NULL,
    [CurrencyCode]   varchar(max) NULL,
    [CurrencyRate]   FLOAT          NULL,
    [UpdatedDateUTC] varchar(max) NULL, -- Xero epoch string
    [ContactID]      varchar(max) NULL,
    [ContactName]    varchar(max) NULL,
    [LineItems]      varchar(max) NULL -- raw JSON array of line item objects
);
GO
