-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_css2].[categories_products] (
    [idProduct]  INT NULL,
    [idCategory] INT NULL,
    [POrder]     INT NULL
);
GO
