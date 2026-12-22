-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_xero].[Accounts] (
    [AccountID]      varchar(max) NULL,
    [Code]           varchar(max) NULL,
    [Name]           varchar(max) NULL,
    [Type]           varchar(max) NULL, -- e.g. BANK, CURRENT, EXPENSE, REVENUE
    [Class]          varchar(max) NULL, -- e.g. ASSET, EQUITY, EXPENSE, LIABILITY, REVENUE
    [Status]         varchar(max) NULL,
    [UpdatedDateUTC] varchar(max) NULL -- Xero epoch string
);
GO
