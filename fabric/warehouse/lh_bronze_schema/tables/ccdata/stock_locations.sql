-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[StockCountedLocations] (
    [StockCode]     VARCHAR (50) NULL,
    [StockLocation] VARCHAR (50) NULL,
    [QtyOnHand]     INT          NULL,
    [QtyOnOrder]    INT          NULL,
    [QtyReserved]   INT          NULL,
    [MinStockLevel] INT          NULL,
    [DateSold]      DATETIME2(6)     NULL,
    [MaxStockLevel] INT          NULL,
    [QtyFaulty]     INT          NULL,
    [DateCounted]   DATETIME2(6)     NULL,
    [BinNo]         VARCHAR (50) NULL
);
GO
