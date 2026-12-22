-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_product_counts] (
    [product_key]       VARCHAR (52)  NOT NULL,
    [date_counted]      DATE          NULL,
    [location_name]     VARCHAR (8000) NULL,
    [quantity_on_hand]  INT           NULL,
    [quantity_on_order] INT           NULL
);
GO
