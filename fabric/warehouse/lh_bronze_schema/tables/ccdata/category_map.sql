-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[Category_Map] (
    [ParentName]  VARCHAR (50) NULL,
    [ChildName]   VARCHAR (50) NULL,
    [Category]    VARCHAR (50) NULL,
    [Subcategory] VARCHAR (50) NULL
);
GO
