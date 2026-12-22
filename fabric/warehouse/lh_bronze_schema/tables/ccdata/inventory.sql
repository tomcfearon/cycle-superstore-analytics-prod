-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
-- Inventory snapshot lives in its own raw schema
CREATE TABLE [raw_ccdata].[Inventory] (
    [stock_key]             varchar(max) NULL,
    [quantity_on_hand_t1]   INT            NULL,
    [quantity_on_hand_t2]   INT            NULL,
    [quantity_on_hand_cara] INT            NULL,
    [query_datetime]        DATETIME2 (7)  NULL,
    [query_date]            DATE           NULL
);
GO
