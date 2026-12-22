-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_inventory] (
    [product_key]           VARCHAR (100) NULL,
    [quantity_on_hand_t1]   INT           NULL,
    [quantity_on_hand_cara] INT           NULL,
    [query_date]            DATE          NULL -- snapshot day; the loader's incremental watermark
);
GO
