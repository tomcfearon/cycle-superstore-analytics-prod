-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_xero].[BankTransactions] (
    [BankTransactionID] varchar(max)   NULL,
    [Type]              varchar(max)   NULL, -- SPEND/RECEIVE (+ -OVERPAYMENT/-PREPAYMENT/-TRANSFER variants)
    [ContactID]         varchar(max)   NULL,
    [ContactName]       varchar(max)   NULL,
    [BankAccountCode]   varchar(max)   NULL,
    [BankAccountName]   varchar(max)   NULL,
    [Date]              varchar(max)   NULL, -- Xero DateString, plain ISO date text (see fn_ParseXeroEpochDate note on Invoices)
    [Reference]         varchar(max)   NULL,
    [CurrencyCode]      varchar(max)   NULL,
    [CurrencyRate]      DECIMAL (38, 18) NULL,
    [SubTotal]          DECIMAL (38, 18) NULL,
    [TotalTax]          DECIMAL (38, 18) NULL,
    [Total]             DECIMAL (38, 18) NULL,
    [Status]            varchar(max)   NULL,
    [UpdatedDateUTC]    varchar(max)   NULL, -- Xero epoch string, e.g. /Date(1770121767397+0000)/
    [LineItems]         varchar(max)   NULL -- raw JSON array of line item objects
);
GO
