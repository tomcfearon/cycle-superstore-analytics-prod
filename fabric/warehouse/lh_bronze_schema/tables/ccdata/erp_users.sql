-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[AdminUsers] (
    [UserID]               INT            NULL,
    [UserName]             varchar(100)  NULL,
    [Password]             varchar(510) NULL,
    [Active]               INT            NULL,
    [Bonus]                FLOAT          NULL,
    [Note]                 VARCHAR (MAX)  NULL,
    [StartDate]            DATETIME2(6)       NULL,
    [SwipeCard]            VARCHAR (10)   NULL,
    [SaleTarget]           INT            NULL,
    [CustomerCode]         VARCHAR (50)   NULL,
    [Engineer]             BIT            NULL,
    [EmpRefNo]             VARCHAR (50)   NULL,
    [BonusCollected]       FLOAT          NULL,
    [UseAllStockLocations] BIT            NULL
);
GO
