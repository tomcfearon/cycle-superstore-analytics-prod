-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_css2].[ProductOptions_T] (
    [idProduct]     INT            NULL,
    [color]         varchar(800) NULL,
    [size]          varchar(200) NULL,
    [LastRefreshed] DATETIME2 (0)  NULL
);
GO
