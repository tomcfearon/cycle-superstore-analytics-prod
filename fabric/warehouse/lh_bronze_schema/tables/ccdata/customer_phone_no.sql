-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[CustomerPhoneNo] (
    [PhoneNo]      VARCHAR (100) NULL,
    [PhoneNoType]  VARCHAR (10)  NULL,
    [CustomerCode] VARCHAR (12)  NULL
);
GO
